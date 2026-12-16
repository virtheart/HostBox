import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import 'account_page.dart';
import 'ai_settings_page.dart';
import 'backup_page.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/skeletons.dart';
import 'alert_history_page.dart';
import 'system_page.dart';

/// 设置页：把网页端设置里的东西搬到手机上，按「告警 → 通知 → Docker」排，
/// 每一项点开都是从底部升起的抽屉，改完直接保存，不在这里堆长表单。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  AlertConf? _alerts;
  Map<String, AlertLive> _live = const {};
  DockerConf? _docker;
  EmailConf? _email;
  ServerInfo? _info;
  bool _hasPassword = false;
  bool _hasPlatformToken = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  HostboxApi? get _api => ref.read(apiProvider);

  Future<void> _load() async {
    final api = _api;
    if (api == null) return;
    try {
      final results = await Future.wait<dynamic>([
        api.alerts(),
        api.dockerConfig(),
        api.emailConfig(),
        api.systemInfo(),
      ]);
      if (!mounted) return;
      final alerts =
          results[0] as ({AlertConf conf, Map<String, AlertLive> live});
      final email =
          results[2]
              as ({EmailConf conf, bool hasPassword, bool hasPlatformToken});
      setState(() {
        _alerts = alerts.conf;
        _live = alerts.live;
        _docker = results[1] as DockerConf;
        _info = results[3] as ServerInfo;
        _email = email.conf;
        _hasPassword = email.hasPassword;
        _hasPlatformToken = email.hasPlatformToken;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    AppToast.show(context, message);
  }

  Future<void> _openSystem() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SystemPage()));
    ref.invalidate(updateInfoProvider);
    if (mounted) await _load();
  }

  void _openAlertHistory() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AlertHistoryPage()));
  }

  void _openAudit() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AuditPage()));
  }

  Future<void> _openAlerts() async {
    final api = _api;
    final conf = _alerts;
    if (api == null || conf == null) return;
    final saved = await _sheet<bool>(
      (ctx) => _AlertSheet(api: api, initial: conf, live: _live),
    );
    if (saved == true) {
      await _load();
      _toast('告警设置已保存');
    }
  }

  Future<void> _openEmail() async {
    final api = _api;
    final conf = _email;
    if (api == null || conf == null) return;
    final saved = await _sheet<bool>(
      (ctx) => _EmailSheet(
        api: api,
        initial: conf,
        hasPassword: _hasPassword,
        hasPlatformToken: _hasPlatformToken,
      ),
    );
    if (saved == true) {
      await _load();
      _toast('邮件配置已保存');
    }
  }

  Future<void> _openDocker() async {
    final api = _api;
    final conf = _docker;
    if (api == null || conf == null) return;
    final saved = await _sheet<bool>(
      (ctx) => _DockerSheet(api: api, initial: conf),
    );
    if (saved == true) {
      await _load();
      _toast('已保存并重启 Docker');
    }
  }

  Future<T?> _sheet<T>(Widget Function(BuildContext) builder) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final server = ref.watch(activeServerProvider);
    final update = ref.watch(updateInfoProvider).valueOrNull;
    final alerts = _alerts;
    return TabPage(
      showBack: true,
      title: '设置',
      subtitle: server == null ? '面板与这台服务器' : server.name,
      onRefresh: _load,
      child: _loading
          ? const SkeletonSettings()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_error != null) ...[
                  _ErrorCard(message: _error!, onRetry: _load),
                  const SizedBox(height: 12),
                ],
                if (alerts != null)
                  _AlertCard(
                    alerts: alerts,
                    live: _live,
                    onTap: _openAlerts,
                    onHistory: _openAlertHistory,
                  ),
                const SizedBox(height: 12),
                if (_email != null)
                  _SettingsGroup(
                    title: '通知',
                    children: [
                      _SettingRow(
                        icon: AppIcons.bell,
                        label: '邮件通知',
                        value: _email!.enabled
                            ? (_email!.recipient.isEmpty
                                  ? '已启用，未填收件人'
                                  : '发往 ${_email!.recipient}')
                            : '未启用',
                        tone: _email!.enabled ? _Tone.ok : _Tone.faint,
                        onTap: _openEmail,
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                if (_docker != null)
                  _SettingsGroup(
                    title: 'Docker',
                    children: [
                      _SettingRow(
                        icon: AppIcons.container,
                        label: '守护进程配置',
                        value: _docker!.dockerOk
                            ? 'v${_docker!.dockerVersion} · 镜像加速 ${_docker!.mirrors.length} 个'
                            : 'Docker 当前不可用',
                        tone: _docker!.dockerOk ? _Tone.ok : _Tone.bad,
                        onTap: _openDocker,
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                _SettingsGroup(
                  title: 'AI 助手',
                  children: [
                    _SettingRow(
                      icon: AppIcons.ai,
                      label: '模型与 Key',
                      value: 'DeepSeek · 思考深度 · 联网搜索',
                      tone: _Tone.faint,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AiSettingsPage(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SettingsGroup(
                  title: '系统',
                  children: [
                    _SettingRow(
                      icon: AppIcons.server,
                      label: '版本与更新',
                      value: update?.available == true
                          ? '发现新版本 v${update!.latest}（当前 v${_info?.version ?? update.current}）'
                          : _info == null
                          ? '正在读取…'
                          : 'v${_info!.version} · ${_info!.dockerOk ? 'Docker 正常' : 'Docker 不可用'}',
                      tone: update?.available == true
                          ? _Tone.warn
                          : _info == null
                          ? _Tone.faint
                          : (_info!.dockerOk ? _Tone.ok : _Tone.warn),
                      onTap: _openSystem,
                    ),
                    _SettingRow(
                      icon: AppIcons.history,
                      label: '操作记录',
                      value: '部署、改配置、删除都留痕',
                      tone: _Tone.faint,
                      onTap: _openAudit,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SettingsGroup(
                  title: '账号',
                  children: [
                    _SettingRow(
                      icon: AppIcons.users,
                      label: '账号与成员',
                      value: '改登录密码、给同事开子账号',
                      tone: _Tone.faint,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AccountPage(),
                        ),
                      ),
                    ),
                    _SettingRow(
                      icon: AppIcons.server,
                      label: '面板地址',
                      value:
                          '${server?.address ?? '—'}${(server?.username ?? '').isEmpty ? '' : ' · ${server!.username}'}',
                      tone: _Tone.faint,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SettingsGroup(
                  title: '数据',
                  children: [
                    _SettingRow(
                      icon: AppIcons.download,
                      label: '备份与恢复',
                      value: '整站打包下载，或用备份包覆盖恢复',
                      tone: _Tone.faint,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BackupPage(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'HostBox · 手机上就能改密码、加成员和备份',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

enum _Tone { ok, warn, bad, faint }

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alerts,
    required this.live,
    required this.onTap,
    required this.onHistory,
  });

  final AlertConf alerts;
  final Map<String, AlertLive> live;
  final VoidCallback onTap;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    final items = <({String label, String key, double limit})>[
      (label: 'CPU', key: 'cpu', limit: alerts.cpu),
      (label: '内存', key: 'mem', limit: alerts.mem),
      (label: '磁盘', key: 'disk', limit: alerts.disk),
    ];
    final channels = [
      if (alerts.inApp) '站内',
      if (alerts.email) '邮件',
      if (alerts.webhook) 'Webhook',
    ];
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AppIcon(AppIcons.alert, size: 16, color: AppColors.ink),
                const SizedBox(width: 6),
                const Text(
                  '监控告警',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: alerts.enabled
                        ? AppColors.okFill
                        : AppColors.curtain,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    alerts.enabled ? '已启用' : '已关闭',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: alerts.enabled
                          ? AppColors.okInk
                          : AppColors.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 15,
                  color: AppColors.inkFaint,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _AlertMini(
                      label: items[i].label,
                      value: (live[items[i].key]?.value ?? 0),
                      limit: items[i].limit,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    channels.isEmpty
                        ? '还没有打开任何通知通道'
                        : '通知通道：${channels.join(' / ')}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onHistory,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      children: const [
                        Text(
                          '超阈回看',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                        AppIcon(
                          AppIcons.chevronRight,
                          size: 13,
                          color: AppColors.accent,
                        ),
                      ],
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

class _AlertMini extends StatelessWidget {
  const _AlertMini({
    required this.label,
    required this.value,
    required this.limit,
  });

  final String label;
  final double value;
  final double limit;

  @override
  Widget build(BuildContext context) {
    final over = limit > 0 && value >= limit;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
        color: over ? AppColors.dangerFill : AppColors.canvas,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkMuted,
                ),
              ),
              const Spacer(),
              Text(
                limit > 0 ? '${limit.toStringAsFixed(0)}%' : '关',
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppColors.inkFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${value.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: over ? AppColors.dangerInk : AppColors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (value / 100).clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: AppColors.gaugeTrack,
              valueColor: AlwaysStoppedAnimation(
                over ? AppColors.dangerInk : AppColors.okInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 7),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkMuted,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1)
                  Padding(
                    padding: const EdgeInsets.only(left: 52),
                    child: Container(height: 1, color: AppColors.line),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
    this.onTap,
  });

  final AppIconData icon;
  final String label;
  final String value;
  final _Tone tone;
  final VoidCallback? onTap;

  Color get _valueColor => switch (tone) {
    _Tone.ok => AppColors.okInk,
    _Tone.warn => AppColors.warnInk,
    _Tone.bad => AppColors.dangerInk,
    _Tone.faint => AppColors.inkMuted,
  };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        child: Row(
          children: [
            AppIcon(icon, size: 17, color: AppColors.inkMuted),
            const SizedBox(width: 11),
            Text(
              label,
              style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: _valueColor),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const AppIcon(
                AppIcons.chevronRight,
                size: 15,
                color: AppColors.inkFaint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dangerFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, color: AppColors.dangerInk),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
    );
  }
}

// ─── 抽屉通用件 ───────────────────────────────────────────────────────────

/// 抽屉外壳：标题、副标题、可滚动内容和底部按钮区，键盘弹出时整体上移。
class _SheetShell extends StatelessWidget {
  const _SheetShell({
    required this.title,
    required this.subtitle,
    required this.children,
    required this.actions,
    this.topAction,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final List<Widget> actions;
  final Widget? topAction;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.5,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (topAction != null) topAction!,
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const AppIcon(
                        AppIcons.close,
                        size: 18,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  10,
                  18,
                  MediaQuery.paddingOf(context).bottom + 14,
                ),
                child: Row(children: actions),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
                ),
                if (hint.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    hint,
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.4,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.accent,
            inactiveTrackColor: AppColors.curtain,
            inactiveThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.obscure = false,
    this.mono = false,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscure;
  final bool mono;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscure,
            maxLines: maxLines,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.ink,
              fontFamily: mono ? 'monospace' : null,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              hintText: hint,
              isDense: true,
              filled: true,
              fillColor: AppColors.canvas,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.onTap,
    this.accent = false,
    this.danger = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool accent;
  final bool danger;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bg = danger
        ? AppColors.dangerInk
        : accent
        ? AppColors.accent
        : AppColors.canvas;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(13),
            border: accent || danger ? null : Border.all(color: AppColors.line),
          ),
          child: busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: accent || danger ? Colors.white : AppColors.ink,
                  ),
                ),
        ),
      ),
    );
  }
}

// ─── 告警抽屉 ─────────────────────────────────────────────────────────────

class _AlertSheet extends StatefulWidget {
  const _AlertSheet({
    required this.api,
    required this.initial,
    required this.live,
  });

  final HostboxApi api;
  final AlertConf initial;
  final Map<String, AlertLive> live;

  @override
  State<_AlertSheet> createState() => _AlertSheetState();
}

class _AlertSheetState extends State<_AlertSheet> {
  late bool _enabled = widget.initial.enabled;
  late bool _inApp = widget.initial.inApp;
  late bool _email = widget.initial.email;
  late bool _webhook = widget.initial.webhook;
  late final _cpu = TextEditingController(text: _num(widget.initial.cpu));
  late final _mem = TextEditingController(text: _num(widget.initial.mem));
  late final _disk = TextEditingController(text: _num(widget.initial.disk));
  late final _cooldown = TextEditingController(
    text: '${widget.initial.cooldownMin}',
  );
  late final _url = TextEditingController(text: widget.initial.webhookUrl);
  bool _saving = false;
  bool _testing = false;
  String? _error;
  String? _notice;

  static String _num(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  @override
  void dispose() {
    _cpu.dispose();
    _mem.dispose();
    _disk.dispose();
    _cooldown.dispose();
    _url.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double fallback) {
    final v = double.tryParse(c.text.trim());
    if (v == null || v < 0 || v > 99) return fallback;
    return v;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.saveAlerts(
        AlertConf(
          enabled: _enabled,
          cpu: _parse(_cpu, 0),
          mem: _parse(_mem, 0),
          disk: _parse(_disk, 0),
          inApp: _inApp,
          email: _email,
          webhook: _webhook,
          webhookUrl: _url.text.trim(),
          cooldownMin: int.tryParse(_cooldown.text.trim()) ?? 30,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$e';
      });
    }
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _error = null;
    });
    try {
      final r = await widget.api.testAlerts();
      if (!mounted) return;
      final msg = r.failed.isEmpty
          ? '测试告警已发送：${r.sent.join('、')}'
          : '已发送：${r.sent.isEmpty ? '无' : r.sent.join('、')}；失败：${r.failed.join('；')}';
      setState(() => _notice = msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: '监控告警',
      subtitle: '连续超过告警线 15 秒才提醒，同一指标在冷却时间内不重复打扰；回落到阈值以下 5 个百分点算恢复。',
      children: [
        if (_error != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.dangerFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppColors.dangerInk),
            ),
          ),
        ],
        if (_notice != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.okFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _notice!,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.okInk,
              ),
            ),
          ),
        ],
        _ToggleRow(
          label: '启用告警',
          hint: '关掉后只保留设置，不再判断和发通知',
          value: _enabled,
          onChanged: (v) => setState(() => _enabled = v),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _Field(
                label: 'CPU 告警线（%）',
                controller: _cpu,
                keyboardType: TextInputType.number,
                hint: '90',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Field(
                label: '内存（%）',
                controller: _mem,
                keyboardType: TextInputType.number,
                hint: '90',
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: _Field(
                label: '磁盘（%）',
                controller: _disk,
                keyboardType: TextInputType.number,
                hint: '85',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Field(
                label: '重复提醒间隔（分钟）',
                controller: _cooldown,
                keyboardType: TextInputType.number,
                hint: '30',
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          '通知通道',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: '站内通知',
          hint: '写进通知列表，同时推给网页和 App',
          value: _inApp,
          onChanged: (v) => setState(() => _inApp = v),
        ),
        _ToggleRow(
          label: '邮件',
          hint: '发到「邮件通知」里配置的收件邮箱',
          value: _email,
          onChanged: (v) => setState(() => _email = v),
        ),
        _ToggleRow(
          label: 'Webhook',
          hint: '向自定义地址 POST 一段 JSON，可接群机器人',
          value: _webhook,
          onChanged: (v) => setState(() => _webhook = v),
        ),
        if (_webhook)
          _Field(
            label: 'Webhook 地址',
            controller: _url,
            hint: 'https://example.com/hooks/hostbox',
            keyboardType: TextInputType.url,
            mono: true,
          ),
      ],
      topAction: TextButton(
        onPressed: _testing || _saving ? null : _test,
        child: Text(
          _testing ? '发送中…' : '发送测试',
          style: const TextStyle(fontSize: 12.5, color: AppColors.accent),
        ),
      ),
      actions: [
        _SheetButton(label: '取消', onTap: () => Navigator.of(context).pop()),
        const SizedBox(width: 10),
        _SheetButton(
          label: '保存',
          accent: true,
          busy: _saving,
          onTap: _saving ? null : _save,
        ),
      ],
    );
  }
}

// ─── 邮件抽屉 ─────────────────────────────────────────────────────────────

class _EmailSheet extends StatefulWidget {
  const _EmailSheet({
    required this.api,
    required this.initial,
    required this.hasPassword,
    required this.hasPlatformToken,
  });

  final HostboxApi api;
  final EmailConf initial;
  final bool hasPassword;
  final bool hasPlatformToken;

  @override
  State<_EmailSheet> createState() => _EmailSheetState();
}

class _EmailSheetState extends State<_EmailSheet> {
  late bool _enabled = widget.initial.enabled;
  late String _mode = widget.initial.mode == 'platform' ? 'platform' : 'smtp';
  late bool _ssl = widget.initial.ssl;
  late final _platformUrl = TextEditingController(
    text: widget.initial.platformUrl,
  );
  late final _platformToken = TextEditingController();
  late final _host = TextEditingController(text: widget.initial.host);
  late final _port = TextEditingController(text: '${widget.initial.port}');
  late final _username = TextEditingController(text: widget.initial.username);
  late final _password = TextEditingController();
  late final _fromName = TextEditingController(text: widget.initial.fromName);
  late final _fromAddr = TextEditingController(text: widget.initial.fromAddr);
  late final _recipient = TextEditingController(text: widget.initial.recipient);
  bool _saving = false;
  bool _testing = false;
  String? _error;
  String? _notice;

  EmailConf _build() => EmailConf(
    enabled: _enabled,
    mode: _mode,
    platformUrl: _platformUrl.text.trim().isEmpty
        ? 'https://hostbox.virtheart.com'
        : _platformUrl.text.trim(),
    platformToken: _platformToken.text.trim(),
    host: _host.text.trim(),
    port: int.tryParse(_port.text.trim()) ?? 465,
    username: _username.text.trim(),
    password: _password.text,
    fromName: _fromName.text.trim(),
    fromAddr: _fromAddr.text.trim(),
    ssl: _ssl,
    recipient: _recipient.text.trim(),
  );

  @override
  void dispose() {
    for (final c in [
      _platformUrl,
      _platformToken,
      _host,
      _port,
      _username,
      _password,
      _fromName,
      _fromAddr,
      _recipient,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.saveEmailConfig(_build());
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$e';
      });
    }
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _error = null;
    });
    try {
      final to = await widget.api.testEmail(_recipient.text.trim());
      if (!mounted) return;
      setState(() => _notice = '测试邮件已发送到 $to');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: '邮件通知',
      subtitle: '部署、停止和告警都可以发一封邮件。密码只保存不回显，留空表示沿用上次填写的密码。',
      children: [
        if (_error != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.dangerFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppColors.dangerInk),
            ),
          ),
        ],
        if (_notice != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.okFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _notice!,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.okInk,
              ),
            ),
          ),
        ],
        _ToggleRow(
          label: '启用邮件通知',
          hint: '推荐接入 HostBox 平台邮件服务，无需每台机器配 SMTP 密码',
          value: _enabled,
          onChanged: (v) => setState(() => _enabled = v),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: _ModeChoice(
                  label: '平台邮件服务（推荐）',
                  selected: _mode == 'platform',
                  onTap: () => setState(() => _mode = 'platform'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ModeChoice(
                  label: '自定义 SMTP',
                  selected: _mode == 'smtp',
                  onTap: () => setState(() => _mode = 'smtp'),
                ),
              ),
            ],
          ),
        ),
        if (_mode == 'platform') ...[
          _Field(
            label: '平台地址',
            controller: _platformUrl,
            hint: 'https://hostbox.virtheart.com',
            mono: true,
          ),
          _Field(
            label: widget.hasPlatformToken
                ? '平台代发令牌（已保存）'
                : '平台代发令牌',
            controller: _platformToken,
            hint: widget.hasPlatformToken
                ? '留空沿用已保存令牌'
                : '从平台后台「邮件服务」复制 hbmail_ 令牌',
            obscure: true,
          ),
        ] else ...[
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _Field(
                  label: 'SMTP 地址',
                  controller: _host,
                  hint: 'smtp.feishu.cn',
                  mono: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _Field(
                  label: '端口',
                  controller: _port,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          _ToggleRow(
            label: 'SSL 直连',
            hint: '465 端口打开，587 STARTTLS 关掉',
            value: _ssl,
            onChanged: (v) => setState(() => _ssl = v),
          ),
          _Field(
            label: 'SMTP 账号',
            controller: _username,
            hint: '登录邮箱',
            mono: true,
          ),
          _Field(
            label: widget.hasPassword ? 'SMTP 密码（已保存）' : 'SMTP 密码',
            controller: _password,
            hint: widget.hasPassword ? '留空沿用上次的密码' : '填写邮箱密码或授权码',
            obscure: true,
          ),
          Row(
            children: [
              Expanded(
                child: _Field(label: '发件人名称', controller: _fromName),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _Field(label: '发件地址', controller: _fromAddr, mono: true),
              ),
            ],
          ),
        ],
        _Field(
          label: '通知收件邮箱',
          controller: _recipient,
          hint: '收告警的人',
          mono: true,
        ),
      ],
      topAction: TextButton(
        onPressed: _testing || _saving ? null : _test,
        child: Text(
          _testing ? '发送中…' : '发送测试',
          style: const TextStyle(fontSize: 12.5, color: AppColors.accent),
        ),
      ),
      actions: [
        _SheetButton(label: '取消', onTap: () => Navigator.of(context).pop()),
        const SizedBox(width: 10),
        _SheetButton(
          label: '保存',
          accent: true,
          busy: _saving,
          onTap: _saving ? null : _save,
        ),
      ],
    );
  }
}

// ─── Docker 抽屉 ──────────────────────────────────────────────────────────

class _DockerSheet extends StatefulWidget {
  const _DockerSheet({required this.api, required this.initial});

  final HostboxApi api;
  final DockerConf initial;

  @override
  State<_DockerSheet> createState() => _DockerSheetState();
}

class _DockerSheetState extends State<_DockerSheet> {
  late final _mirrors = TextEditingController(
    text: widget.initial.mirrors.join('\n'),
  );
  late final _maxSize = TextEditingController(text: widget.initial.logMaxSize);
  late final _maxFile = TextEditingController(text: widget.initial.logMaxFile);
  late final _dataRoot = TextEditingController(text: widget.initial.dataRoot);
  bool _saving = false;
  bool _confirm = false;
  String? _error;

  @override
  void dispose() {
    _mirrors.dispose();
    _maxSize.dispose();
    _maxFile.dispose();
    _dataRoot.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.saveDockerConfig(
        mirrors: _mirrors.text
            .split('\n')
            .map((m) => m.trim())
            .where((m) => m.isNotEmpty)
            .toList(),
        logMaxSize: _maxSize.text.trim(),
        logMaxFile: _maxFile.text.trim(),
        dataRoot: _dataRoot.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _confirm = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'Docker 守护进程',
      subtitle:
          '改动会写入 ${widget.initial.path}，保存后 Docker 会重启，容器按重启策略自动拉起；新配置起不来会自动还原。',
      children: [
        if (_error != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.dangerFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppColors.dangerInk),
            ),
          ),
        ],
        if (_confirm) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warnFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              '保存后 Docker 会重启，正在运行的容器会短暂中断。确认继续吗？',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.warnInk,
              ),
            ),
          ),
        ],
        _Field(
          label: '镜像加速地址（一行一个）',
          controller: _mirrors,
          hint: 'https://docker.m.daocloud.io',
          mono: true,
          maxLines: 3,
          keyboardType: TextInputType.url,
        ),
        Row(
          children: [
            Expanded(
              child: _Field(
                label: '单个日志文件上限',
                controller: _maxSize,
                hint: '20m',
                mono: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Field(
                label: '保留日志文件数',
                controller: _maxFile,
                hint: '3',
                mono: true,
              ),
            ),
          ],
        ),
        _Field(
          label: '数据目录（data-root，留空用默认）',
          controller: _dataRoot,
          hint: '/var/lib/docker',
          mono: true,
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _rawPreview(widget.initial.raw),
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.6,
              color: AppColors.inkMuted,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ],
      actions: [
        _SheetButton(
          label: '取消',
          onTap: _saving ? null : () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 10),
        if (!_confirm)
          _SheetButton(
            label: '保存',
            accent: true,
            onTap: _saving ? null : () => setState(() => _confirm = true),
          )
        else
          _SheetButton(
            label: '确认重启',
            danger: true,
            busy: _saving,
            onTap: _saving ? null : _save,
          ),
      ],
    );
  }

  String _rawPreview(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 'daemon.json 还不存在，保存时会新建。';
    return text.length > 600 ? '${text.substring(0, 600)}\n…' : text;
  }
}

class _ModeChoice extends StatelessWidget {
  const _ModeChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.accentSoft : AppColors.canvas,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.4)
                : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.accent : AppColors.inkMuted,
          ),
        ),
      ),
    );
  }
}
