import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';

/// 备份与恢复：整站打包下载，或把备份包传回去覆盖当前数据。
///
/// 备份里含着全部项目代码、证书和数据库，网页端也是同一套接口；
/// 手机上做完备份直接调系统分享，存到「文件」或发给自己的网盘都行。
class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  bool _backingUp = false;
  int _received = 0;
  int _total = 0;
  DateTime? _lastBackup;
  int _lastSize = 0;

  String? _pickedPath;
  String? _pickedName;
  bool _restoring = false;
  String? _restoreMessage;

  String _size(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    var v = bytes.toDouble();
    var i = 0;
    while (v >= 1024 && i < units.length - 1) {
      v /= 1024;
      i++;
    }
    return '${v.toStringAsFixed(v >= 100 || i == 0 ? 0 : 1)} ${units[i]}';
  }

  Future<void> _backup() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    setState(() {
      _backingUp = true;
      _received = 0;
      _total = 0;
    });
    try {
      final bytes = await api.downloadBackup(
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total > 0 ? total : 0;
          });
        },
      );
      if (!mounted) return;
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now();
      final name =
          'hostbox-backup-${stamp.year}${stamp.month.toString().padLeft(2, '0')}${stamp.day.toString().padLeft(2, '0')}.tar.gz';
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(bytes);
      setState(() {
        _lastBackup = stamp;
        _lastSize = bytes.length;
      });
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/gzip')],
          subject: 'HostBox 备份',
        ),
      );
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _backingUp = false);
    }
  }

  Future<void> _pick() async {
    final files = await FilePicker.pickFiles(
      dialogTitle: '选择 hostbox-backup.tar.gz',
      type: FileType.any,
    );
    if (files.isEmpty || !mounted) return;
    final picked = files.first;
    final path = picked.path;
    if (path == null) return;
    setState(() {
      _pickedPath = path;
      _pickedName = picked.name;
      _restoreMessage = null;
    });
  }

  Future<void> _restore() async {
    final path = _pickedPath;
    final api = ref.read(apiProvider);
    if (path == null || api == null) return;
    final ok = await _confirmRestore();
    if (ok != true || !mounted) return;
    setState(() => _restoring = true);
    try {
      final message = await api.restoreBackup(path);
      if (!mounted) return;
      setState(() {
        _restoreMessage = message;
        _pickedPath = null;
        _pickedName = null;
      });
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  Future<void> _restart() async {
    try {
      await ref.read(apiProvider)?.restartPanel();
      if (!mounted) return;
      AppToast.show(context, '面板正在重启，十几秒后重新连接');
      setState(() => _restoreMessage = null);
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    }
  }

  Future<bool?> _confirmRestore() => showDialog<bool>(
    context: context,
    barrierColor: AppColors.ink.withValues(alpha: 0.42),
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.dangerFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const AppIcon(
                    AppIcons.alert,
                    size: 18,
                    color: AppColors.dangerInk,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    '导入这个备份？',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              '导入会覆盖当前的项目目录和数据库（账号、部署历史、审计记录）。'
              '导入本身不会立刻生效，需要重启面板。',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.6,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _pickedName ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.inkFaint,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx, false),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx, true),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.dangerInk,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Text(
                        '覆盖并导入',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: TabPage(
        showBack: true,
        title: '备份与恢复',
        subtitle: '整站打包，含项目代码、证书与数据库',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const AppIcon(
                          AppIcons.download,
                          size: 17,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          '立即备份',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '把全部项目配置、代码目录、.env、证书和数据库打成一个 tar.gz。'
                    '项目多、镜像大时会到上百 MB，打包期间别退出这个页面。',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.65,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  if (_lastBackup != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const AppIcon(
                          AppIcons.checkCircle,
                          size: 13,
                          color: AppColors.okInk,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '刚刚已打包 ${_size(_lastSize)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.okInk,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  _ActionButton(
                    label: _backingUp
                        ? '正在打包…${_received > 0 ? ' ${_size(_received)}${_total > 0 ? ' / ${_size(_total)}' : ''}' : ''}'
                        : '打包并分享',
                    icon: AppIcons.download,
                    accent: true,
                    busy: _backingUp,
                    onTap: _backingUp ? null : _backup,
                  ),
                  if (_backingUp) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _total > 0 ? _received / _total : null,
                        minHeight: 3,
                        backgroundColor: AppColors.canvas,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.warnFill,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const AppIcon(
                          AppIcons.history,
                          size: 17,
                          color: AppColors.warnInk,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          '恢复备份',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '选择之前的 hostbox-backup.tar.gz。导入会覆盖当前数据，重启面板后生效；'
                    '动手前建议先在这里做一份当前备份。',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.65,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _restoring ? null : _pick,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        children: [
                          const AppIcon(
                            AppIcons.file,
                            size: 15,
                            color: AppColors.inkMuted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _pickedName ?? '选择备份文件',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: _pickedName == null
                                    ? AppColors.inkFaint
                                    : AppColors.ink,
                              ),
                            ),
                          ),
                          const AppIcon(
                            AppIcons.chevronRight,
                            size: 14,
                            color: AppColors.inkFaint,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ActionButton(
                    label: _restoring ? '正在上传并校验…' : '导入并覆盖',
                    icon: AppIcons.refresh,
                    danger: true,
                    busy: _restoring,
                    onTap: _pickedPath == null || _restoring ? null : _restore,
                  ),
                  if (_restoreMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.okFill,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _restoreMessage!,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.55,
                              color: AppColors.okInk,
                            ),
                          ),
                          const SizedBox(height: 10),
                          GestureDetector(
                            onTap: _restart,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.okInk,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                '立即重启面板',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '备份包等同于这台服务器的钥匙，请只放在可信的位置。',
              style: TextStyle(fontSize: 11, color: AppColors.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.accent = false,
    this.danger = false,
    this.busy = false,
  });

  final String label;
  final AppIconData icon;
  final VoidCallback? onTap;
  final bool accent;
  final bool danger;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final bg = !enabled
        ? AppColors.canvas
        : danger
        ? AppColors.dangerInk
        : accent
        ? AppColors.accent
        : AppColors.canvas;
    final fg = !enabled
        ? AppColors.inkFaint
        : danger || accent
        ? Colors.white
        : AppColors.ink;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(13),
          border: enabled && (accent || danger)
              ? null
              : Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(
              icon,
              size: 15,
              color: busy ? fg.withValues(alpha: 0.6) : fg,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: busy ? fg.withValues(alpha: 0.75) : fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}