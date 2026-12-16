import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api.dart';
import 'models.dart';
import 'providers.dart';

/// AI 助手页的状态。
class AiChatState {
  const AiChatState({
    required this.chats,
    this.chatId,
    this.blocks = const [],
    this.live = const [],
    this.busy = false,
    this.pending,
    this.usage,
    this.loading = false,
    this.error,
  });

  /// 最近的对话列表。
  final List<AiChat> chats;
  final String? chatId;

  /// 当前对话里已经落库的内容。
  final List<AiBlock> blocks;

  /// 正在流式输出的部分，结束后以服务端落库的内容为准。
  final List<AiBlock> live;
  final bool busy;

  /// 等待用户确认的操作。
  final AiPending? pending;
  final AiUsage? usage;
  final bool loading;
  final String? error;

  List<AiBlock> get all => [...blocks, ...live];

  AiChatState copyWith({
    List<AiChat>? chats,
    String? chatId,
    bool clearChatId = false,
    List<AiBlock>? blocks,
    List<AiBlock>? live,
    bool? busy,
    AiPending? pending,
    bool clearPending = false,
    AiUsage? usage,
    bool? loading,
    String? error,
  }) => AiChatState(
    chats: chats ?? this.chats,
    chatId: clearChatId ? null : (chatId ?? this.chatId),
    blocks: blocks ?? this.blocks,
    live: live ?? this.live,
    busy: busy ?? this.busy,
    pending: clearPending ? null : (pending ?? this.pending),
    usage: usage ?? this.usage,
    loading: loading ?? this.loading,
    error: error,
  );
}

/// 对话列表、流式输出、确认流程都在这里；切换服务器后整个状态重建。
class AiChatController extends StateNotifier<AiChatState> {
  AiChatController(this._api) : super(const AiChatState(chats: [])) {
    loadChats();
  }

  final HostboxApi? _api;
  CancelToken? _cancel;

  Future<void> loadChats() async {
    final api = _api;
    if (api == null) return;
    try {
      state = state.copyWith(chats: await api.assistantChats());
    } catch (_) {
      /* 列表拉不到不影响发消息 */
    }
  }

  Future<void> openChat(String id) async {
    if (state.busy || _api == null) return;
    _cancel?.cancel();
    state = state.copyWith(
      chatId: id,
      blocks: const [],
      live: const [],
      loading: true,
      clearPending: true,
    );
    try {
      final detail = await _api.assistantChat(id);
      state = state.copyWith(
        blocks: detail.turns.expand(AiBlock.fromItems).toList(),
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: '$e');
    }
  }

  void newChat() {
    if (state.busy) return;
    state = AiChatState(chats: state.chats);
  }

  Future<void> deleteChat(String id) async {
    final api = _api;
    if (api == null) return;
    try {
      await api.deleteAssistantChat(id);
      if (id == state.chatId) {
        state = AiChatState(
          chats: state.chats.where((c) => c.id != id).toList(),
        );
      } else {
        state = state.copyWith(
          chats: state.chats.where((c) => c.id != id).toList(),
        );
      }
    } catch (e) {
      state = state.copyWith(error: '$e');
    }
  }

  Future<void> send(String text) async {
    final t = text.trim();
    if (t.isEmpty || state.busy || state.pending != null) return;
    state = state.copyWith(
      blocks: [...state.blocks, AiUserBlock(t)],
      live: const [],
      usage: null,
      error: null,
    );
    await _run('/assistant/chat', {'chatId': state.chatId ?? '', 'text': t});
  }

  Future<void> confirm(bool approve) async {
    final p = state.pending;
    if (p == null || state.busy) return;
    state = state.copyWith(live: const [], clearPending: true, error: null);
    await _run('/assistant/confirm', {'pendingId': p.id, 'approve': approve});
  }

  void clearError() => state = state.copyWith(error: null);

  AiPending? get pending => state.pending;
  bool get busy => state.busy;

  /// 用户点停止：中断请求，已经输出到的内容保留在页面上。
  void stop() => _cancel?.cancel('stopped');

  Future<void> _run(String path, Map<String, Object?> body) async {
    final api = _api;
    if (api == null) return;
    final cancel = CancelToken();
    _cancel = cancel;
    state = state.copyWith(busy: true);
    try {
      await for (final ev in api.assistantSend(path, body, cancel)) {
        _apply(ev);
      }
      // 流结束后以服务端落库的内容为准。
      final id = state.chatId;
      await loadChats();
      if (id != null) {
        final detail = await api.assistantChat(id);
        state = state.copyWith(
          blocks: detail.turns.expand(AiBlock.fromItems).toList(),
          live: const [],
        );
      }
    } catch (e) {
      if (cancel.isCancelled) {
        // 用户主动停止：把已输出的部分留在页面上。
        state = state.copyWith(
          blocks: [...state.blocks, ...state.live],
          live: const [],
        );
      } else {
        state = state.copyWith(error: e is ApiException ? e.message : '$e');
      }
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
      state = state.copyWith(busy: false);
    }
  }

  void _apply(Map<String, dynamic> ev) {
    switch (_s(ev['type'])) {
      case 'start':
        final id = _s(ev['chatId']);
        if (id.isNotEmpty) state = state.copyWith(chatId: id);
        break;
      case 'thinking':
        _append('think', _s(ev['delta']));
        break;
      case 'text':
        _append('bot', _s(ev['delta']));
        break;
      case 'item':
        final item = ev['item'];
        if (item is! Map) break;
        final it = Map<String, dynamic>.from(item);
        switch (_s(it['type'])) {
          case 'reasoning':
            _seal('think', _contentText(it['content']));
            break;
          case 'message':
            _seal('bot', _contentText(it['content']));
            break;
          case 'function_call':
            state = state.copyWith(
              live: [
                ...state.live,
                ...AiBlock.fromItems([it]),
              ],
            );
            break;
        }
        break;
      case 'tool':
        final callId = _s(ev['callId']);
        final result = _s(ev['result']);
        state = state.copyWith(
          live: [
            for (final b in state.live)
              if (b is AiCallBlock && b.callId == callId)
                b.copyWith(result: result)
              else
                b,
          ],
        );
        break;
      case 'confirm':
        final c = ev['confirm'];
        state = state.copyWith(
          pending: c is Map
              ? AiPending.fromJson(Map<String, dynamic>.from(c))
              : null,
          clearPending: c is! Map,
        );
        break;
      case 'usage':
        final u = ev['usage'];
        if (u is Map) {
          state = state.copyWith(
            usage: AiUsage.fromJson(Map<String, dynamic>.from(u)),
          );
        }
        break;
      case 'error':
        state = state.copyWith(
          error: _s(ev['error']).isEmpty ? '请求失败' : _s(ev['error']),
        );
        break;
    }
  }

  /// 往实时区末尾接一段文字：最后一块还是打开的同类块就续写，否则新开一块。
  void _append(String kind, String delta) {
    if (delta.isEmpty) return;
    final live = [...state.live];
    final last = live.isEmpty ? null : live.last;
    if (kind == 'think' && last is AiThinkBlock && last.live) {
      live[live.length - 1] = last.copyWith(text: last.text + delta);
    } else if (kind == 'bot' && last is AiBotBlock && last.live) {
      live[live.length - 1] = last.copyWith(text: last.text + delta);
    } else {
      live.add(
        kind == 'think'
            ? AiThinkBlock(delta, live: true)
            : AiBotBlock(delta, live: true),
      );
    }
    state = state.copyWith(live: live);
  }

  /// 一条模型输出完整落地：把对应的实时块标记为结束，后续文字另起一块。
  void _seal(String kind, String text) {
    final live = [...state.live];
    if (live.isEmpty) return;
    final last = live.last;
    if (kind == 'think' && last is AiThinkBlock) {
      live[live.length - 1] = last.copyWith(
        text: last.text.isEmpty ? text : last.text,
        live: false,
      );
    } else if (kind == 'bot' && last is AiBotBlock) {
      live[live.length - 1] = last.copyWith(
        text: last.text.isEmpty ? text : last.text,
        live: false,
      );
    } else {
      return;
    }
    state = state.copyWith(live: live);
  }
}

final aiChatProvider = StateNotifierProvider<AiChatController, AiChatState>((
  ref,
) {
  return AiChatController(ref.watch(apiProvider));
});

String _s(dynamic v) => v == null ? '' : '$v';

String _contentText(dynamic content) {
  if (content is! List) return '';
  return content.whereType<Map>().map((c) => _s(c['text'])).join();
}
