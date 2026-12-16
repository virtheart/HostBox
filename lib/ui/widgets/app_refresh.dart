import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSliverRefreshControl, RefreshIndicatorMode;
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';

/// App 风格的下拉刷新：橙色胶囊 + 旋转的刷新图标，替代 Material 默认的转圈。
/// 内部用 [CupertinoSliverRefreshControl] 处理拖拽手感，只重画指示器。
class AppRefresh extends StatefulWidget {
  const AppRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final EdgeInsets padding;

  @override
  State<AppRefresh> createState() => _AppRefreshState();
}

class _AppRefreshState extends State<AppRefresh>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  Future<void> _refresh() async {
    _spin.repeat();
    try {
      await widget.onRefresh();
    } finally {
      _spin.stop();
      _spin.value = 0;
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      // Cupertino 式下拉需要允许过度滚动，Android 默认的 Clamping 拉不出指示器。
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        CupertinoSliverRefreshControl(
          refreshTriggerPullDistance: 84,
          refreshIndicatorExtent: 64,
          onRefresh: _refresh,
          builder: (_, state, pulledExtent, _, _) =>
              _RefreshHead(state: state, pulled: pulledExtent, spin: _spin),
        ),
        SliverPadding(
          padding: widget.padding,
          sliver: SliverToBoxAdapter(child: widget.child),
        ),
      ],
    );
  }
}

class _RefreshHead extends StatelessWidget {
  const _RefreshHead({
    required this.state,
    required this.pulled,
    required this.spin,
  });

  final RefreshIndicatorMode state;
  final double pulled;
  final AnimationController spin;

  @override
  Widget build(BuildContext context) {
    // 拖拽过程中高度跟手，刷新中固定 64。
    final h = state == RefreshIndicatorMode.refresh ||
            state == RefreshIndicatorMode.done
        ? 64.0
        : pulled.clamp(0.0, 64.0);
    final busy = state == RefreshIndicatorMode.refresh;
    final armed = state == RefreshIndicatorMode.armed;
    final text = busy
        ? '正在刷新'
        : state == RefreshIndicatorMode.done
        ? '已更新'
        : armed
        ? '松开刷新'
        : '下拉刷新';

    return SizedBox(
      height: h,
      child: Center(
        child: AnimatedOpacity(
          opacity: h < 20 ? 0 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.line),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy)
                  RotationTransition(
                    turns: spin,
                    child: const AppIcon(AppIcons.refresh,
                        size: 18, color: AppColors.accent),
                  )
                else if (state == RefreshIndicatorMode.done)
                  const AppIcon(AppIcons.check,
                      size: 18, color: AppColors.accent)
                else
                  AnimatedRotation(
                    turns: armed ? 0.5 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: AppIcon(AppIcons.refresh,
                        size: 18, color: armed ? AppColors.accent : AppColors.inkMuted),
                  ),
                const SizedBox(width: 8),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: armed || busy ? AppColors.accent : AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
