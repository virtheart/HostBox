import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/skeletons.dart';

/// 镜像：本机全部 Docker 镜像，看清占用空间、有没有被容器引用，再决定删还是留。
class ImagesPage extends ConsumerStatefulWidget {
  const ImagesPage({super.key});

  @override
  ConsumerState<ImagesPage> createState() => _ImagesPageState();
}

class _ImagesPageState extends ConsumerState<ImagesPage> {
  List<DockerImage> _items = [];
  bool _loading = true;
  bool _inFlight = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (_inFlight) return;
    _inFlight = true;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final api = ref.read(apiProvider);
      if (api == null) return;
      final items = await api.images();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } catch (e) {
      if (mounted && !silent) setState(() => _error = '$e');
    } finally {
      _inFlight = false;
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  int get _dangling => _items.where((i) => i.dangling).length;
  int get _totalSize => _items.fold(0, (sum, i) => sum + i.size);

  Future<void> _pull() async {
    final controller = TextEditingController();
    final target = await showDialog<String>(
      context: context,
      barrierColor: AppColors.ink.withValues(alpha: 0.42),
      builder: (ctx) => _PullDialog(controller: controller),
    );
    if (!mounted || target == null || target.isEmpty) return;
    _toast('正在拉取 $target…');
    try {
      await ref.read(apiProvider)!.pullImage(target);
      if (!mounted) return;
      _toast('已拉取 $target');
      await _load(silent: true);
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  Future<void> _prune() async {
    try {
      final freed = await ref.read(apiProvider)!.pruneImages();
      if (!mounted) return;
      _toast(freed > 0 ? '已清理悬空镜像，释放 ${formatBytes(freed)}' : '没有可清理的悬空镜像');
      await _load(silent: true);
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  /// [ask] 为 false 表示调用方（镜像抽屉）已经确认过了，这里只负责删。
  Future<void> _remove(DockerImage img, {bool ask = true}) async {
    if (ask) {
      final ok = await showDialog<bool>(
        context: context,
        barrierColor: AppColors.ink.withValues(alpha: 0.42),
        builder: (ctx) => _ConfirmDialog(
          title: '删除镜像',
          message: '删除「${img.title}」会释放 ${formatBytes(img.size)}，之后要用时得重新拉取。',
        ),
      );
      if (ok != true) return;
    }
    try {
      await ref.read(apiProvider)!.removeImage(img.id);
      if (!mounted) return;
      _toast('已删除 ${img.title}');
      await _load(silent: true);
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  Future<void> _openImage(DockerImage img) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) =>
          _ImageSheet(image: img, onRemove: () => _remove(img, ask: false)),
    );
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(apiProvider, (prev, next) {
      if (prev != next) _load();
    });
    return TabPage(
      showBack: true,
      title: '镜像',
      subtitle: _loading
          ? '正在读取…'
          : '${_items.length} 个镜像 · 占用 ${formatBytes(_totalSize)}',
      actions: [
        IconButton(
          tooltip: '拉取镜像',
          onPressed: _pull,
          icon: const AppIcon(AppIcons.add, color: AppColors.ink),
        ),
      ],
      onRefresh: () => _load(silent: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_dangling > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _PruneBar(count: _dangling, onTap: _prune),
            ),
          if (_error != null)
            StateHint(message: _error!, onRetry: () => _load())
          else if (_loading && _items.isEmpty)
            const SkeletonRows(count: 4, height: 86)
          else if (_items.isEmpty)
            const StateHint(message: '还没有镜像，点右上角「＋」拉取一个')
          else
            for (final img in _items) ...[
              _ImageCard(
                image: img,
                onTap: () => _openImage(img),
                onRemove: img.inUse ? null : () => _remove(img),
              ),
              const SizedBox(height: 9),
            ],
        ],
      ),
    );
  }
}

/// 一张镜像卡：名字 + 状态徽章 / ID 与大小 / 创建时间。
class _ImageCard extends StatelessWidget {
  const _ImageCard({required this.image, required this.onTap, this.onRemove});

  final DockerImage image;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final badgeColor = image.inUse
        ? AppColors.okInk
        : (image.dangling ? AppColors.warnInk : AppColors.inkMuted);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      image.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  _Badge(
                    text: image.inUse ? '使用中' : (image.dangling ? '悬空' : '未使用'),
                    color: badgeColor,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    image.id,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontFamily: 'monospace',
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    formatBytes(image.size),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      imageTime(image.created),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.inkFaint,
                      ),
                    ),
                  ),
                  if (onRemove != null)
                    IconButton(
                      tooltip: '删除镜像',
                      visualDensity: VisualDensity.compact,
                      onPressed: onRemove,
                      icon: const AppIcon(
                        AppIcons.delete,
                        size: 16,
                        color: AppColors.inkMuted,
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
}

/// 悬空镜像提示条：一条就能清掉，别让它们悄悄占空间。
class _PruneBar extends StatelessWidget {
  const _PruneBar({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentSoft,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
          child: Row(
            children: [
              const AppIcon(AppIcons.layers, size: 16, color: AppColors.accent),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  '$count 个悬空镜像可以清理',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const Text(
                '清理',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
              const AppIcon(
                AppIcons.chevronRight,
                size: 14,
                color: AppColors.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 镜像详情抽屉：完整 tag 列表、大小、创建时间，以及删除入口。
class _ImageSheet extends StatelessWidget {
  const _ImageSheet({required this.image, required this.onRemove});

  final DockerImage image;

  /// 删除动作交回列表页：抽屉先关掉，再弹确认。
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      // 抽屉底部按钮离手势条留够距离，否则贴着屏幕边缘不好点。
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottom + 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  image.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              _Badge(
                text: image.inUse ? '使用中' : (image.dangling ? '悬空' : '未使用'),
                color: image.inUse
                    ? AppColors.okInk
                    : (image.dangling ? AppColors.warnInk : AppColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _row('镜像 ID', image.id, mono: true),
          _row('大小', formatBytes(image.size)),
          _row('创建时间', imageTime(image.created)),
          _row('标签', image.tags.isEmpty ? '（无标签，悬空镜像）' : image.tags.join('、')),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: image.inUse
                  ? null
                  : () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        barrierColor: AppColors.ink.withValues(alpha: 0.42),
                        builder: (_) => _ConfirmDialog(
                          title: '删除镜像',
                          message:
                              '删除「${image.title}」会释放 ${formatBytes(image.size)}，之后要用时得重新拉取。',
                        ),
                      );
                      if (ok != true || !context.mounted) return;
                      Navigator.of(context).pop();
                      onRemove();
                    },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: image.inUse
                    ? AppColors.glassSoft
                    : AppColors.dangerFill,
                foregroundColor: image.inUse
                    ? AppColors.inkMuted
                    : AppColors.dangerInk,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(image.inUse ? '被容器占用，先删容器' : '删除镜像'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool mono = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 62,
          child: Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontFamily: mono ? 'monospace' : null,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _PullDialog extends StatefulWidget {
  const _PullDialog({required this.controller});

  final TextEditingController controller;

  @override
  State<_PullDialog> createState() => _PullDialogState();
}

class _PullDialogState extends State<_PullDialog> {
  @override
  Widget build(BuildContext context) {
    final value = widget.controller.text.trim();
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '拉取镜像',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '填镜像名和标签，例如 nginx:alpine、redis:7；不写标签默认 latest。大镜像可能要几分钟。',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: widget.controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
              style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
              decoration: InputDecoration(
                hintText: 'nginx:alpine',
                isDense: true,
                filled: true,
                fillColor: AppColors.glassSoft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: _dialogButtonStyle(
                      background: AppColors.canvas,
                      foreground: AppColors.ink,
                    ),
                    child: const Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: value.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(value),
                    style: _dialogButtonStyle(
                      background: AppColors.accent,
                      foreground: Colors.white,
                    ),
                    child: const Text(
                      '拉取',
                      style: TextStyle(
                        fontSize: 14.5,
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

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                height: 1.55,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: _dialogButtonStyle(
                      background: AppColors.canvas,
                      foreground: AppColors.ink,
                    ),
                    child: const Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: _dialogButtonStyle(
                      background: AppColors.dangerInk,
                      foreground: Colors.white,
                    ),
                    child: const Text(
                      '删除',
                      style: TextStyle(
                        fontSize: 14.5,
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

/// 弹窗里的按钮：和容器停止确认框一致的两枚通栏按钮。
ButtonStyle _dialogButtonStyle({
  required Color background,
  required Color foreground,
}) => FilledButton.styleFrom(
  backgroundColor: background,
  foregroundColor: foreground,
  minimumSize: const Size.fromHeight(44),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
);

/// 镜像创建时间：近的按「几天前」，远的给日期。
String imageTime(int unix) {
  if (unix <= 0) return '—';
  final diff = DateTime.now().millisecondsSinceEpoch ~/ 1000 - unix;
  if (diff < 3600) return '${(diff ~/ 60).clamp(1, 59)} 分钟前';
  if (diff < 86400) return '${diff ~/ 3600} 小时前';
  if (diff < 86400 * 30) return '${diff ~/ 86400} 天前';
  final d = DateTime.fromMillisecondsSinceEpoch(unix * 1000);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
