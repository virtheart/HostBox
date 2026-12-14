import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'skeletons.dart';

/// 容器日志快看：只拉最近 [tail] 行，等宽字体、可复制，底部可刷新。
class ContainerLogsSheet extends ConsumerStatefulWidget {
  const ContainerLogsSheet({super.key, required this.id, required this.name});

  final String id;
  final String name;

  @override
  ConsumerState<ContainerLogsSheet> createState() => _ContainerLogsSheetState();
}

class _ContainerLogsSheetState extends ConsumerState<ContainerLogsSheet> {
  static const _tail = 300;

  String _text = '';
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lines = await ref.read(apiProvider)!.containerLogs(
        widget.id,
        tail: _tail,
      );
      if (!mounted) return;
      setState(() => _text = lines.isEmpty ? '（这个容器还没有输出日志）' : lines.join('\n'));
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (ctx, controller) => Column(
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
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '日志',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.name} · 最近 $_tail 行',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '刷新',
                  onPressed: _loading ? null : _load,
                  icon: const AppIcon(AppIcons.refresh, size: 20),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const AppIcon(AppIcons.close, size: 20),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1A17),
                  borderRadius: BorderRadius.circular(14),
                ),
                clipBehavior: Clip.antiAlias,
                child: _body(controller),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(ScrollController controller) {
    if (_loading && _text.isEmpty) {
      return const SingleChildScrollView(child: SkeletonLogLines(lines: 12));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFFF2B8AE)),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsets.all(14),
      child: SelectableText(
        _text,
        style: const TextStyle(
          fontSize: 11,
          height: 1.55,
          color: Color(0xFFE6E1D8),
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}