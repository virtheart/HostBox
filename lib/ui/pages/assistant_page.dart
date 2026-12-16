import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/assistant.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/app_background.dart';
import '../theme/app_icons.dart';
import 'ai_settings_page.dart';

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
    'range': {
      '30m': '近 30 分钟',
      '1h': '近 1 小时',
      '3h': '近 3 小时',
      '24h': '近 24 小时',
      '7d': '近 7 天',
    },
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

  /// 调试用：HB_OPEN_HISTORY=1 时进页面自动弹出历史对话，方便截图。
  static const _openHistory = bool.fromEnvironment('HB_OPEN_HISTORY');

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_trackBottom);
    if (kDebugMode && _openHistory) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showHistory());
    }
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

  Future<void> _openAiSettings() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AiSettingsPage()));
    if (!mounted) return;
    ref.invalidate(aiConfiguredProvider);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(aiChatProvider, (prev, next) {
      final p = next.pending;
      final justOpened = p != null && prev?.pending?.id != p.id;
      final streamEnded = prev?.busy == true && !next.busy;
      if (p != null && !_sheetOpen && (justOpened || streamEnded)) {
        _showConfirmSheet(p);
      }
      if (prev?.all.length != next.all.length ||
          prev?.pending != next.pending ||
          prev?.busy != next.busy) {
        _follow();
      }
    });
    final s = ref.watch(aiChatProvider);
    final configuredAsync = ref.watch(aiConfiguredProvider);
    final configured = configuredAsync.valueOrNull;
    AiChat? current;
    for (final c in s.chats) {
      if (c.id == s.chatId) {
        current = c;
        break;
      }
    }

    final Widget body;
    if (configured == true) {
      body = Stack(
        children: [
          Positioned.fill(child: _thread(s)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _floatingComposer(s),
          ),
        ],
      );
    } else if (configuredAsync.isLoading && configured == null) {
      body = _checkingView();
    } else if (configuredAsync.hasError && configured == null) {
      body = _configErrorView(configuredAsync.error);
    } else {
      body = _unconfiguredView();
    }

    return PopScope(
      canPop: !s.busy,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final ctl = ref.read(aiChatProvider.notifier);
        if (s.pending != null) {
          ctl.confirm(false);
        } else {
          ctl.stop();
        }
      },
      child: Material(
        type: MaterialType.transparency,
        child: AppBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _header(
                  current?.title ?? (s.chatId == null ? null : '对话'),
                  configured: configured == true,
                ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 历史对话：底部抽屉列出全部会话。
  void _showHistory() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _HistorySheet(
        onPick: (id) {
          Navigator.of(ctx).pop();
          _pickChat(id);
        },
      ),
    );
  }

  bool _sheetOpen = false;

  /// 写操作确认：独立底部抽屉，下滑或点遮罩视为取消。
  void _showConfirmSheet(AiPending p) {
    _sheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _ConfirmSheet(pending: p),
    ).whenComplete(() {
      _sheetOpen = false;
      final ctl = ref.read(aiChatProvider.notifier);
      if (ctl.pending?.id == p.id && !ctl.busy) ctl.confirm(false);
    });
  }

  Widget _header(String? chatTitle, {required bool configured}) {
    final s = ref.watch(aiChatProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            visualDensity: VisualDensity.compact,
            icon: const AppIcon(AppIcons.back, color: AppColors.ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI 助手',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  configured
                      ? (chatTitle ?? '一句话查看状态、排查问题')
                      : '需要配置模型 API Key 后使用',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (configured) ...[
            IconButton(
              tooltip: '新对话',
              visualDensity: VisualDensity.compact,
              onPressed: s.busy ? null : () => _pickChat(null),
              icon: const AppIcon(AppIcons.chatAdd, color: AppColors.ink),
            ),
            IconButton(
              tooltip: '历史对话',
              visualDensity: VisualDensity.compact,
              onPressed: s.busy ? null : _showHistory,
              icon: const AppIcon(AppIcons.history, color: AppColors.ink),
            ),
          ],
          IconButton(
            tooltip: 'AI 设置',
            visualDensity: VisualDensity.compact,
            onPressed: s.busy ? null : _openAiSettings,
            icon: const AppIcon(AppIcons.keyOff, color: AppColors.ink),
          ),
        ],
      ),
    );
  }

  Widget _checkingView() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.accent,
            ),
          ),
          SizedBox(height: 12),
          Text(
            '正在检查 AI 配置…',
            style: TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _configErrorView(Object? error) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.line),
            boxShadow: const [
              BoxShadow(
                color: Color(0x102B241B),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.dangerFill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const AppIcon(
                  AppIcons.error,
                  size: 26,
                  color: AppColors.dangerInk,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                '无法读取 AI 配置',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${error ?? '请检查服务器连接后重试'}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => ref.invalidate(aiConfiguredProvider),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.canvas,
                        foregroundColor: AppColors.ink,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('重试'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _openAiSettings,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.onAccent,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('前往 AI 设置'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _unconfiguredView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 40),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.line),
            boxShadow: const [
              BoxShadow(
                color: Color(0x122B241B),
                blurRadius: 22,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const AppIcon(
                  AppIcons.ai,
                  size: 28,
                  color: AppColors.onAccent,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '尚未配置 AI API Key',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'AI 助手需要连接大模型 API Key 才能为你巡检服务器、分析容器日志和协助部署。配置完成后即可立即使用。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _openAiSettings,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '前往配置 API Key',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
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
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const AppIcon(
              AppIcons.ai,
              size: 28,
              color: AppColors.onAccent,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            '有什么要处理的？',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '用一句话查看状态、排查问题，确认后还能替你部署。',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.inkMuted,
            ),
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
    final bottom = _composerH + 18;
    if (all.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: _welcome(),
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottom),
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
            padding: const EdgeInsets.fromLTRB(0, 6, 0, 6),
            child: Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  s.pending != null ? '等待你确认' : '正在思考…',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        if (s.usage != null && !s.busy && s.pending == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 4, 0, 0),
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
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.45,
                color: AppColors.onAccent,
              ),
            ),
          ),
        );
      case AiBotBlock():
        return SizedBox(
          width: double.infinity,
          child: Theme(
            data: Theme.of(context).copyWith(
              extensions: [
                GptMarkdownThemeData(
                  brightness: Theme.of(context).brightness,
                  h1: const TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                  h2: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                  h3: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                  h4: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                  h5: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                  h6: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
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
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: AppColors.ink,
              ),
            ),
          ),
        );
      case AiThinkBlock():
        return _StepTile(
          icon: b.live ? AppIcons.hourglass : AppIcons.think,
          label: b.live ? '思考中…' : '思考过程',
          body: b.text,
        );
      case AiCallBlock():
        final args = _argSummary(b.args);
        return _StepTile(
          icon: b.failed
              ? AppIcons.error
              : b.result == null
              ? AppIcons.hourglass
              : b.name == 'web_search'
              ? AppIcons.search
              : AppIcons.tool,
          label: _toolLabel[b.name] ?? b.name,
          args: args.isEmpty ? null : args,
          body: b.result ?? '',
          failed: b.failed,
        );
    }
  }

  final _composerKey = GlobalKey();
  double _composerH = 110;

  /// 悬浮输入栏：底部带渐隐过渡 + 高斯模糊毛玻璃，避免滚动文字从输入框下方透出。
  Widget _floatingComposer(AiChatState s) {
    final busy = s.busy;
    final pending = s.pending;
    final canType = !busy && pending == null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = _composerKey.currentContext?.size?.height;
      if (h != null && (h - _composerH).abs() > 1) {
        setState(() => _composerH = h);
      }
    });
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        key: _composerKey,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IgnorePointer(
            child: Container(
              height: 22,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.canvas.withValues(alpha: 0.0),
                    AppColors.canvas.withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
          ),
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.canvas.withValues(alpha: 0.58),
                      AppColors.canvas.withValues(alpha: 0.92),
                    ],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (s.error != null) _errorBanner(s.error!),
                        Container(
                          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: AppColors.line),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1A000000),
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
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
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: AppColors.ink,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: pending != null
                                        ? '请先确认或取消这次操作'
                                        : '比如：看看演示站点为什么访问不了',
                                    hintStyle: const TextStyle(
                                      fontSize: 14.5,
                                      color: AppColors.inkMuted,
                                    ),
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              SizedBox(
                                width: 44,
                                height: 44,
                                child: busy
                                    ? IconButton.filled(
                                        tooltip: '停止',
                                        onPressed: () => ref
                                            .read(aiChatProvider.notifier)
                                            .stop(),
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppColors.inkFaint,
                                        ),
                                        icon: const AppIcon(
                                          AppIcons.stop,
                                          size: 20,
                                          color: AppColors.onAccent,
                                        ),
                                      )
                                    : IconButton.filled(
                                        tooltip: '发送',
                                        onPressed:
                                            canType &&
                                                _controller.text
                                                    .trim()
                                                    .isNotEmpty
                                            ? () => _send(_controller.text)
                                            : null,
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppColors.accent,
                                          disabledBackgroundColor:
                                              AppColors.accentSoft,
                                        ),
                                        icon: AppIcon(
                                          AppIcons.arrowUp,
                                          size: 20,
                                          color: canType
                                              ? AppColors.onAccent
                                              : AppColors.inkMuted,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String message) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.dangerFill,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        const AppIcon(AppIcons.error, size: 18, color: AppColors.dangerInk),
        const SizedBox(width: 8),
        Expanded(
          child: SelectableText(
            message,
            style: const TextStyle(fontSize: 13, color: AppColors.dangerInk),
          ),
        ),
        InkWell(
          onTap: () => ref.read(aiChatProvider.notifier).clearError(),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: AppIcon(
              AppIcons.close,
              size: 16,
              color: AppColors.dangerInk,
            ),
          ),
        ),
      ],
    ),
  );
}

/// 历史对话抽屉。
class _HistorySheet extends ConsumerStatefulWidget {
  const _HistorySheet({required this.onPick});

  final void Function(String id) onPick;

  @override
  ConsumerState<_HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends ConsumerState<_HistorySheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  static String _when(DateTime t) {
    final now = DateTime.now();
    final d = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(t.year, t.month, t.day)).inDays;
    final hm =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (d == 0) return '今天 $hm';
    if (d == 1) return '昨天 $hm';
    return '${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} $hm';
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(aiChatProvider.select((s) => s.chats));
    final current = ref.watch(aiChatProvider.select((s) => s.chatId));
    final q = _query.text.trim().toLowerCase();
    final chats = q.isEmpty
        ? all
        : all.where((c) => c.title.toLowerCase().contains(q)).toList();
    final maxH = MediaQuery.sizeOf(context).height * 0.72;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '历史对话',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Text(
                    q.isEmpty ? '${all.length} 条' : '${chats.length} / ${all.length} 条',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => widget.onPick(''),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accent,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const AppIcon(AppIcons.add, size: 18),
                    label: const Text(
                      '新对话',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    const AppIcon(
                      AppIcons.search,
                      size: 15,
                      color: AppColors.inkFaint,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: TextField(
                        controller: _query,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.ink,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: '搜对话标题',
                          hintStyle: TextStyle(
                            fontSize: 12,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ),
                    ),
                    if (q.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _query.clear();
                          setState(() {});
                        },
                        child: const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: AppIcon(
                            AppIcons.close,
                            size: 13,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Flexible(
              child: chats.isEmpty && all.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 30),
                      child: Column(
                        children: [
                          const AppIcon(
                            AppIcons.search,
                            size: 30,
                            color: AppColors.inkFaint,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '没有标题包含「${_query.text.trim()}」的对话',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  : chats.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Column(
                        children: [
                          AppIcon(
                            AppIcons.chat,
                            size: 34,
                            color: AppColors.inkFaint,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '还没有对话，问点什么吧',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      itemCount: chats.length,
                      itemBuilder: (context, i) {
                        final c = chats[i];
                        final active = c.id == current;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.accentSoft
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => widget.onPick(c.id),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? AppColors.accent
                                          : AppColors.canvas,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: AppIcon(
                                      AppIcons.ai,
                                      size: 17,
                                      color: active
                                          ? AppColors.onAccent
                                          : AppColors.inkMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                c.title.isEmpty
                                                    ? '新对话'
                                                    : c.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: active
                                                      ? FontWeight.w600
                                                      : FontWeight.w500,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                            ),
                                            if (active) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.accent,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  '当前',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    color: AppColors.onAccent,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _when(c.updatedAt),
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.inkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: '删除',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => ref
                                        .read(aiChatProvider.notifier)
                                        .deleteChat(c.id),
                                    icon: const AppIcon(
                                      AppIcons.delete,
                                      size: 20,
                                      color: AppColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 写操作确认抽屉：独立于对话流，从底部弹出。
class _ConfirmSheet extends ConsumerWidget {
  const _ConfirmSheet({required this.pending});

  final AiPending pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(aiChatProvider.select((s) => s.busy));
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.warnFill,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  AppIcons.warning,
                  size: 26,
                  color: AppColors.warnInk,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              pending.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              pending.detail,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            ref.read(aiChatProvider.notifier).confirm(false);
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.canvas,
                      foregroundColor: AppColors.ink,
                      overlayColor: AppColors.accent.withValues(alpha: 0.08),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: busy
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            ref.read(aiChatProvider.notifier).confirm(true);
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.onAccent,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      '确认执行',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.ink,
          ),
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

  final AppIconData icon;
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
      padding: const EdgeInsets.symmetric(vertical: 1),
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
                  AppIcon(widget.icon, size: 15, color: color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                  if (widget.args != null) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.args!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ),
                  ],
                  if (!empty) ...[
                    const SizedBox(width: 6),
                    AppIcon(
                      _open ? AppIcons.expandLess : AppIcons.expandMore,
                      size: 16,
                      color: AppColors.inkFaint,
                    ),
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
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
