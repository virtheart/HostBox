import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/assistant.dart';
import '../../core/models.dart';
import '../theme/app_colors.dart';
import '../widgets/app_background.dart';

/// AI 助手对话页：流式输出、思考过程、工具步骤和写操作确认都在这里。
class AssistantPage extends ConsumerStatefulWidget {
  const AssistantPage({super.key});

  @override
  ConsumerState<AssistantPage> createState() => _AssistantPageState();
}

const _quickAsks = ['巡检这台服务器', '看看所有容器的状态', '哪个项目有服务没在运行', '演示站点最近的日志有没有报错'];

const _toolLabel = {
  'get_overview': '读取主机概况',
  'list_projects': '读取项目列表',
  'list_containers': '读取容器列表',
  'get_monitor_series': '读取监控曲线',
  'get_project_logs': '读取服务日志',
  'get_job': '读取任务结果',
  'list_domains': '读取域名列表',
  'web_search': '联网搜索',
  'deploy_project': '部署项目',
  'stop_project': '停止项目',
  'restart_container': '重启容器',
};

const _argLabel = {
  'projectId': '项目 #',
  'service': '服务 ',
  'tail': '最近 ',
  'range': '范围 ',
  'container': '容器 ',
  'jobId': '任务 ',
};

String _argSummary(Map<String, dynamic> args) {
  const valueLabel = {
    'range': {'30m': '近 30 分钟', '1h': '近 1 小时', '3h': '近 3 小时', '24h': '近 24 小时', '7d': '近 7 天'},
    'all': {'true': '包含已停止', 'false': '仅运行中'},
  };
  return args.entries
      .where((e) => e.value != null && '${e.value}' != '')
      .map((e) {
        final mapped = valueLabel[e.key]?['${e.value}'];
        if (mapped != null) return mapped;
        return '${_argLabel[e.key] ?? e.key}${e.value is Map || e.value is List ? jsonEncode(e.value) : e.value}';
      })
      .join(' · ');
}

class _AssistantPageState extends ConsumerState<AssistantPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _inputFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_trackBottom);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  /// 距离底部很近时才自动跟随滚动，用户往上翻的时候不打扰。
  double _stick = 0;

  void _trackBottom() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    _stick = pos.maxScrollExtent - pos.pixels;
  }

  void _follow() {
    if (_stick > 220) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    _controller.clear();
    _stick = 0;
    HapticFeedback.lightImpact();
    await ref.read(aiChatProvider.notifier).send(t);
  }

  void _pickChat(String? id) {
    final ctl = ref.read(aiChatProvider.notifier);
    if (id == null || id.isEmpty) {
      ctl.newChat();
    } else {
      ctl.openChat(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(aiChatProvider, (prev, next) {
      if (prev?.all.length != next.all.length ||
          prev?.pending != next.pending ||
          prev?.busy != next.busy) {
        _follow();
      }
    });
    final s = ref.watch(aiChatProvider);
    AiChat? current;
    for (final c in s.chats) {
      if (c.id == s.chatId) {
        current = c;
        break;
      }
    }

    return PopScope(
      canPop: !s.busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(aiChatProvider.notifier).stop();
      },
      child: Material(
        type: MaterialType.transparency,
        child: AppBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _header(current?.title ?? (s.chatId == null ? null : '对话')),
                Expanded(child: s.all.isEmpty ? _welcome() : _thread(s)),
                _composer(s),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(String? chatTitle) {
    final s = ref.watch(aiChatProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI 助手',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                Text(
                  chatTitle ?? '一句话查看状态、排查问题',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '新对话',
            onPressed: s.busy ? null : () => _pickChat(null),
            icon: const Icon(Icons.add_comment_outlined, color: AppColors.ink),
          ),
          PopupMenuButton<String>(
            tooltip: '最近对话',
            enabled: !s.busy,
            onSelected: _pickChat,
            icon: const Icon(Icons.history_rounded, color: AppColors.ink),
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                value: '',
                child: Text(s.chatId == null ? '新对话（当前）' : '新对话', style: const TextStyle(fontSize: 13.5)),
              ),
              for (final c in s.chats.take(12))
                PopupMenuItem<String>(
                  value: c.id,
                  child: Text(
                    c.title.isEmpty ? '新对话' : c.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: c.id == s.chatId ? AppColors.accent : AppColors.ink,
                      fontWeight: c.id == s.chatId ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _welcome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
      child: Column(
        children: [
          const SizedBox(height: 48),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.auto_awesome_rounded, size: 28, color: AppColors.onAccent),
          ),
          const SizedBox(height: 18),
          const Text(
            '有什么要处理的？',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          const SizedBox(height: 8),
          const Text(
            '用一句话查看状态、排查问题，确认后还能替你部署。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (final q in _quickAsks)
                _Chip(label: q, onTap: () => _send(q)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _thread(AiChatState s) {
    final all = s.all;
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      itemCount: all.length + 1,
      itemBuilder: (context, i) {
        if (i == all.length) return _tail(s);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: _blockView(all[i]),
        );
      },
    );
  }

  Widget _tail(AiChatState s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.busy && s.live.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(38, 6, 12, 6),
            child: Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                ),
                const SizedBox(width: 10),
                Text(
                  s.pending != null ? '等待你确认' : '正在思考…',
                  style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
        if (s.usage != null && !s.busy)
          Padding(
            padding: const EdgeInsets.fromLTRB(38, 4, 12, 0),
            child: Text(
              '本轮 ${s.usage!.total} tokens（输入 ${s.usage!.input}，输出 ${s.usage!.output}'
              '${s.usage!.reasoning > 0 ? '，其中思考 ${s.usage!.reasoning}' : ''}）',
              style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
            ),
          ),
      ],
    );
  }

  Widget _blockView(AiBlock b) {
    switch (b) {
      case AiUserBlock():
        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(6),
              ),
            ),
            child: SelectableText(
              b.text,
              style: const TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.onAccent),
            ),
          ),
        );
      case AiBotBlock():
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _avatar(),
            const SizedBox(width: 10),
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  extensions: [
                    GptMarkdownThemeData(
                      brightness: Theme.of(context).brightness,
                      h1: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700, height: 1.35),
                      h2: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.35),
                      h3: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.4),
                      h4: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.4),
                      h5: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.4),
                      h6: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.4),
                      autoAddDividerLineAfterH1: false,
                      linkColor: AppColors.accent,
                      styleSheet: const GptMarkdownStyleSheet(
                        blockSpacing: 8,
                        table: TableStyle(overflow: TableOverflow.wrap),
                      ),
                    ),
                  ],
                ),
                child: GptMarkdown(
                  b.text,
                  style: const TextStyle(fontSize: 14.5, height: 1.55, color: AppColors.ink),
                ),
              ),
            ),
          ],
        );
      case AiThinkBlock():
        return _StepTile(
          icon: b.live ? Icons.hourglass_top_rounded : Icons.psychology_alt_rounded,
          label: b.live ? '思考中…' : '思考过程',
          body: b.text,
        );
      case AiCallBlock():
        final args = _argSummary(b.args);
        return _StepTile(
          icon: b.failed
              ? Icons.error_outline_rounded
              : b.result == null
                  ? Icons.hourglass_top_rounded
                  : b.name == 'web_search'
                      ? Icons.travel_explore_rounded
                      : Icons.build_circle_outlined,
          label: _toolLabel[b.name] ?? b.name,
          args: args.isEmpty ? null : args,
          body: b.result ?? '',
          failed: b.failed,
        );
    }
  }

  Widget _avatar() {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(9)),
      child: const Icon(Icons.auto_awesome_rounded, size: 15, color: AppColors.onAccent),
    );
  }

  Widget _composer(AiChatState s) {
    final busy = s.busy;
    final pending = s.pending;
    final canType = !busy && pending == null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.error != null) _errorBanner(s.error!),
            if (pending != null) _pendingCard(pending, busy),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _inputFocus,
                    enabled: canType,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.newline,
                    keyboardType: TextInputType.multiline,
                    onSubmitted: (_) => _send(_controller.text),
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 15, color: AppColors.ink),
                    decoration: InputDecoration(
                      hintText: pending != null ? '请先确认或取消上面的操作' : '比如：看看演示站点为什么访问不了',
                      hintStyle: const TextStyle(fontSize: 14.5, color: AppColors.inkMuted),
                      filled: true,
                      fillColor: AppColors.canvas,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 46,
                  height: 46,
                  child: busy
                      ? IconButton.filled(
                          tooltip: '停止',
                          onPressed: () => ref.read(aiChatProvider.notifier).stop(),
                          style: IconButton.styleFrom(backgroundColor: AppColors.inkFaint),
                          icon: const Icon(Icons.stop_rounded, size: 20, color: AppColors.onAccent),
                        )
                      : IconButton.filled(
                          tooltip: '发送',
                          onPressed: canType && _controller.text.trim().isNotEmpty
                              ? () => _send(_controller.text)
                              : null,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            disabledBackgroundColor: AppColors.accentSoft,
                          ),
                          icon: Icon(Icons.arrow_upward_rounded,
                              size: 20, color: canType ? AppColors.onAccent : AppColors.inkMuted),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'AI 会先读取真实数据再回答；部署、停止、重启需要你确认后才会执行。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.inkFaint),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorBanner(String message) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.dangerFill, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.dangerInk),
            const SizedBox(width: 8),
            Expanded(
              child: SelectableText(message, style: const TextStyle(fontSize: 13, color: AppColors.dangerInk)),
            ),
            InkWell(
              onTap: () => ref.read(aiChatProvider.notifier).clearError(),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 16, color: AppColors.dangerInk),
              ),
            ),
          ],
        ),
      );

  Widget _pendingCard(AiPending p, bool busy) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.warnFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.warnInk.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, size: 20, color: AppColors.warnInk),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    p.title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              p.detail,
              style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.inkMuted),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: busy ? null : () => ref.read(aiChatProvider.notifier).confirm(false),
                  child: const Text('取消'),
                ),
                const SizedBox(width: 6),
                FilledButton(
                  onPressed: busy ? null : () => ref.read(aiChatProvider.notifier).confirm(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                  ),
                  child: const Text('确认执行'),
                ),
              ],
            ),
          ],
        ),
      );
}

/// 快捷问题胶囊。
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.line),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.ink),
        ),
      ),
    );
  }
}

/// 思考过程 / 工具调用：一行标题，点开看内容。
class _StepTile extends StatefulWidget {
  const _StepTile({
    required this.icon,
    required this.label,
    required this.body,
    this.args,
    this.failed = false,
  });

  final IconData icon;
  final String label;
  final String? args;
  final String body;

  final bool failed;

  @override
  State<_StepTile> createState() => _StepTileState();
}

class _StepTileState extends State<_StepTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final empty = widget.body.trim().isEmpty;
    final color = widget.failed ? AppColors.dangerInk : AppColors.inkMuted;
    return Padding(
      padding: const EdgeInsets.only(left: 38, top: 1, bottom: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: empty
                ? null
                : () => setState(() {
                      _open = !_open;
                      HapticFeedback.selectionClick();
                    }),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(widget.icon, size: 15, color: color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: color),
                    ),
                  ),
                  if (widget.args != null) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.args!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
                      ),
                    ),
                  ],
                  if (!empty) ...[
                    const SizedBox(width: 6),
                    Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 16, color: AppColors.inkFaint),
                  ],
                ],
              ),
            ),
          ),
          if (_open && !empty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 2, bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.line),
              ),
              constraints: const BoxConstraints(maxHeight: 240),
              child: SingleChildScrollView(
                child: SelectableText(
                  widget.body,
                  style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.inkMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
