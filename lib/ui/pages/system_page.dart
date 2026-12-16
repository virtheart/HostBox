import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/segmented_pills.dart';
import '../theme/app_icons.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/skeletons.dart';

/// 系统：面板版本、更新源、检查更新、重启面板。
///
/// 备份与恢复涉及整包导入导出，手机上操作容易出事，仍然留在网页端。
class SystemPage extends ConsumerStatefulWidget {
  const SystemPage({super.key});

  @override
  ConsumerState<SystemPage> createState() => _SystemPageState();
}

class _SystemPageState extends ConsumerState<SystemPage> {
  ServerInfo? _server;
  UpdateInfo? _update;
  bool _loading = true;
  bool _checking = false;
  bool _saving = false;
  bool _upgrading = false;
  String? _upgradeStage;
  bool _restarting = false;
  String? _error;
  final _manifest = TextEditingController();
  bool _manifestTouched = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _manifest.dispose();
    super.dispose();
  }

  HostboxApi? get _api => ref.read(apiProvider);

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final server = await _api!.systemInfo();
      if (!mounted) return;
      setState(() => _server = server);
      final update = await _api!.checkUpdateWithFallback(server: server);
      if (!mounted) return;
      setState(() {
        _update = update;
        if (!_manifestTouched) {
          _manifest.text = update.usingDefault ? '' : update.manifest;
        }
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    try {
      final r = await _api!.checkUpdateWithFallback(server: _server);
      if (!mounted) return;
      setState(() => _update = r);
      if (r.available) {
        AppToast.show(context, '有新版本 v${r.latest}');
      } else {
        AppToast.show(context, '已经是最新版本');
      }
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _saveManifest() async {
    setState(() => _saving = true);
    try {
      await _api!.setUpdateSource(_manifest.text.trim());
      if (!mounted) return;
      setState(() => _manifestTouched = false);
      AppToast.show(
        context,
        _manifest.text.trim().isEmpty ? '已恢复使用默认官方更新源' : '自定义更新源已保存',
      );
      ref.invalidate(updateInfoProvider);
      await _load(silent: true);
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showLegacyUpgradeDialog(UpdateInfo update) async {
    const cmd = 'curl -fsSL https://hostbox.virtheart.com/install.sh | bash';
    await showAppConfirmDialog(
      context,
      title: '需要升级一次旧版面板',
      message:
          '当前服务器面板（v${update.current}）尚未内置在线热升级接口。在服务器终端运行以下命令升级到 v${update.latest} 后，后续版本即可直接在 App 和网页端一键更新：',
      confirmLabel: '复制升级命令',
      icon: AppIcons.terminal,
      tone: AppDialogTone.info,
      codeBlock: cmd,
      onConfirm: () async {
        await Clipboard.setData(const ClipboardData(text: cmd));
        if (mounted) AppToast.show(context, '升级命令已复制');
      },
    );
  }

  Future<void> _applyUpgrade() async {
    final update = _update;
    final api = _api;
    if (update == null || api == null) return;
    if (!update.canUpgrade) {
      await _showLegacyUpgradeDialog(update);
      return;
    }

    final ok = await showAppConfirmDialog(
      context,
      title: '一键更新到 v${update.latest}？',
      message: '升级过程中面板会重启约 10–30 秒，正在运行的项目和容器不受影响。',
      confirmLabel: '立即更新',
      icon: AppIcons.download,
      tone: AppDialogTone.accent,
    );
    if (ok != true || !mounted) return;

    setState(() {
      _upgrading = true;
      _upgradeStage = '正在下载并安装新版本…';
    });
    try {
      await api.upgradePanel();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _upgrading = false;
        _upgradeStage = null;
      });
      if (e.status == 404) {
        await _showLegacyUpgradeDialog(update);
      } else {
        AppToast.show(context, e.message);
      }
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _upgrading = false;
        _upgradeStage = null;
      });
      AppToast.show(context, '$e');
      return;
    }

    if (!mounted) return;
    setState(() => _upgradeStage = '面板正在重启，等待恢复…');

    final deadline = DateTime.now().add(const Duration(seconds: 60));
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    var recovered = false;
    while (mounted && DateTime.now().isBefore(deadline)) {
      try {
        final info = await api.systemInfo();
        if (info.version == update.latest || isNewerSemver(info.version, update.current)) {
          recovered = true;
          break;
        }
      } catch (_) {
        // 重启过程短暂连不上是正常的
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }

    if (!mounted) return;
    setState(() {
      _upgrading = false;
      _upgradeStage = null;
    });
    unawaited(ref.read(overviewProvider.notifier).silentRefresh());
    ref.invalidate(updateInfoProvider);
    await _load(silent: true);
    if (!mounted) return;
    AppToast.show(
      context,
      recovered ? '面板已升级到 v${update.latest}' : '面板正在重启，请稍后下拉刷新查看新版本',
    );
  }

  Future<void> _restart() async {
    final ok = await showAppConfirmDialog(
      context,
      title: '重启面板？',
      message: '面板会中断几秒钟，正在部署的任务不受影响；重启期间这个页面会短暂连不上。',
      confirmLabel: '确认重启',
      icon: AppIcons.refresh,
      tone: AppDialogTone.warning,
    );
    if (ok != true) return;
    setState(() => _restarting = true);
    try {
      await _api!.restartPanel();
      if (!mounted) return;
      AppToast.show(context, '面板正在重启，几秒后自动恢复');
    } catch (e) {
      // 重启会主动断开连接，这种情况下 dio 报错是正常的，不当成失败。
      if (mounted) AppToast.show(context, '面板正在重启，几秒后自动恢复');
    } finally {
      if (mounted) setState(() => _restarting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final server = _server;
    final update = _update;
    return TabPage(
      showBack: true,
      title: '系统',
      subtitle: server == null
          ? '正在读取…'
          : 'v${server.version} · ${_shortOs(server.os)} · ${server.arch}',
      onRefresh: () => _load(silent: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null)
            StateHint(message: _error!, onRetry: () => _load())
          else if (_loading && server == null)
            const SkeletonRows(count: 3, height: 92, icon: false)
          else ...[
            Row(
              children: [
                Expanded(
                  child: _Kpi(
                    label: '面板版本',
                    value: 'v${server?.version ?? '—'}',
                    foot: update?.available == true
                        ? '可更新到 ${update!.latest}'
                        : '当前已是最新',
                    icon: AppIcons.server,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _Kpi(
                    label: 'Docker',
                    value: (server?.dockerOk ?? false) ? '正常' : '不可用',
                    foot: (server?.docker ?? '').isEmpty
                        ? '未检测到 Docker'
                        : _short((server?.docker)!),
                    icon: AppIcons.container,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _Kpi(
                    label: '面板域名',
                    value: (server?.domain ?? '').isEmpty ? '未设置' : '已绑定',
                    foot: (server?.domain ?? '').isEmpty
                        ? '未设置对外域名'
                        : (server?.domain)!,
                    icon: AppIcons.globe,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _Card(
              title: '版本更新',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '留空即默认使用官方更新源自动比对版本，无需手动填写；也可填写自定义返回 version、notes、url 的 JSON 地址。',
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.6,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _manifest,
                    onChanged: (_) {
                      if (!_manifestTouched) {
                        setState(() => _manifestTouched = true);
                      }
                    },
                    keyboardType: TextInputType.url,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.ink,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          '默认官方源（https://hostbox.virtheart.com/api/updates/latest）',
                      hintStyle: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkFaint,
                      ),
                      filled: true,
                      fillColor: AppColors.canvas,
                      isDense: true,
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
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _PillButton(
                        label: _saving ? '保存中…' : '保存更新源',
                        onTap: _saving ? null : _saveManifest,
                      ),
                      const SizedBox(width: 8),
                      _PillButton(
                        label: _checking ? '检查中…' : '检查更新',
                        onTap: _checking ? null : _check,
                      ),
                    ],
                  ),
                  if (update != null && update.available) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.infoFill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '有新版本 ${update.latest}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.infoInk,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            update.notes.isEmpty ? '没有附更新说明' : update.notes,
                            style: const TextStyle(
                              fontSize: 10.5,
                              height: 1.55,
                              color: AppColors.infoInk,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _PillButton(
                                label: _upgrading
                                    ? (_upgradeStage ?? '升级中…')
                                    : '一键更新到 v${update.latest}',
                                fillColor: AppColors.accent,
                                inkColor: AppColors.onAccent,
                                onTap: _upgrading ? null : _applyUpgrade,
                              ),
                              if (update.url.isNotEmpty)
                                GestureDetector(
                                  onTap: () async {
                                    final uri = Uri.tryParse(update.url);
                                    if (uri == null) return;
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      '下载安装包 ›',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.infoInk,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              title: '面板',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '重启只会让面板服务重连，容器和项目照常运行。改过监听端口、证书或 daemon 设置后用它生效。',
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.6,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PillButton(
                    label: _restarting ? '重启中…' : '重启面板',
                    danger: true,
                    onTap: _restarting ? null : _restart,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '备份与恢复会打包整份配置和数据库，手机上容易误操作，请到网页端「设置 · 系统」处理。',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.6,
                color: AppColors.inkFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _short(String s) =>
      s.length <= 26 ? s : '${s.substring(0, 26)}…';

  /// 「Debian GNU/Linux 12 (bookworm)」这类长名字在这里只需要一个短标识。
  static String _shortOs(String os) {
    var v = os.split('(').first.trim();
    v = v.replaceAll('GNU/Linux', '').trim();
    return v.replaceAll(RegExp(r'\s+'), ' ');
  }
}

/// 操作记录：谁在什么时候做了什么，最新的在前。
class AuditPage extends ConsumerStatefulWidget {
  const AuditPage({super.key});

  @override
  ConsumerState<AuditPage> createState() => _AuditPageState();
}

class _AuditPageState extends ConsumerState<AuditPage> {
  List<AuditEntry> _items = const [];
  bool _loading = true;
  String? _error;

  final _query = TextEditingController();
  String _filter = '';

  static const _filters = <PillOption<String>>[
    PillOption('', '全部'),
    PillOption('deploy', '部署'),
    PillOption('container', '容器'),
    PillOption('config', '配置'),
    PillOption('account', '账号'),
    PillOption('delete', '删除'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// 把动作名归到五类里：删除优先判定，其余按关键词。后端只给动作文本，
  /// 分类放在前端做，新加的动作也能落进「全部」而不丢。
  static String _kindOf(AuditEntry e) {
    final a = e.action;
    bool has(List<String> keys) => keys.any(a.contains);
    if (has(const ['删除'])) return 'delete';
    if (has(const ['账号', '密码', '密钥', '登录'])) return 'account';
    if (has(const ['容器', '镜像'])) return 'container';
    if (has(const ['部署', '构建', '启动', '停止', '重启', '回滚'])) {
      return 'deploy';
    }
    if (has(const ['配置', '域名', '设置', '导入', '导出', '备份', 'Docker'])) {
      return 'config';
    }
    return '';
  }

  /// 当前筛出来的记录：先按分类，再按关键词（动作/对象/说明/账号）。
  List<AuditEntry> get _shown {
    final q = _query.text.trim().toLowerCase();
    return _items.where((e) {
      if (_filter.isNotEmpty && _kindOf(e) != _filter) return false;
      if (q.isEmpty) return true;
      return '${e.action} ${e.target} ${e.detail} ${e.actor}'
          .toLowerCase()
          .contains(q);
    }).toList();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final items = await ref.read(apiProvider)!.audit();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) setState(() => _error = '$e');
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    return TabPage(
      showBack: true,
      title: '操作记录',
      subtitle: _loading && _items.isEmpty
          ? '正在读取…'
          : shown.length == _items.length
          ? '最近 ${_items.length} 条 · 保留最多 500 条'
          : '筛出 ${shown.length} 条 · 共 ${_items.length} 条',
      onRefresh: () => _load(silent: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_items.isNotEmpty) ...[
            SegmentedPills<String>(
              value: _filter,
              options: _filters,
              onChanged: (v) => setState(() => _filter = v),
            ),
            const SizedBox(height: 10),
            Container(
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
                        hintText: '搜动作、对象或说明',
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ),
                  ),
                  if (_query.text.isNotEmpty)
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
            const SizedBox(height: 12),
          ],
          if (_error != null)
            StateHint(message: _error!, onRetry: () => _load())
          else if (_loading && _items.isEmpty)
            const SkeletonRows(count: 8, height: 62)
          else if (_items.isEmpty)
            const StateHint(message: '还没有操作记录')
          else if (shown.isEmpty)
            StateHint(
              message: _query.text.trim().isEmpty
                  ? '这一类还没有记录'
                  : '没有匹配「${_query.text.trim()}」的记录',
            )
          else
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0x0D000000)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A2B241B),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < shown.length; i++) ...[
                      _AuditRow(entry: shown[i]),
                      if (i != shown.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 16,
                          color: Color(0x0F000000),
                        ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({required this.entry});

  final AuditEntry entry;

  static String _when(DateTime? t) {
    if (t == null) return '';
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 7) return '${diff.inDays} 天前';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final detail = entry.detail.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.action.isEmpty ? '操作' : entry.action,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _when(entry.createdAt),
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.inkFaint,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            // 账号和目标常常是同一个名字（admin · admin），去重后只显示一次。
            {
              if (entry.actor.isNotEmpty) entry.actor,
              if (entry.target.isNotEmpty) entry.target,
            }.join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.inkMuted,
              fontFamily: 'monospace',
            ),
          ),
          if (detail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                height: 1.5,
                color: AppColors.inkFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 白底卡片 + 左上角小标题。
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x0D000000)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A2B241B),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

/// 小 KPI：标签 + 大值 + 一行说明。
class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.label,
    required this.value,
    required this.foot,
    required this.icon,
  });

  final String label;
  final String value;
  final String foot;
  final AppIconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x0D000000)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(icon, size: 13, color: AppColors.inkFaint),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            foot,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9.5, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}

/// 填色胶囊按钮：常规用浅底，危险动作用淡红底。
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onTap,
    this.danger = false,
    this.fillColor,
    this.inkColor,
  });

  final String label;
  final VoidCallback? onTap;
  final bool danger;
  final Color? fillColor;
  final Color? inkColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fill = fillColor ?? (danger ? AppColors.dangerFill : AppColors.canvas);
    final ink = inkColor ?? (danger ? AppColors.dangerInk : AppColors.ink);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}
