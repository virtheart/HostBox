import 'package:material_ui/material_ui.dart';

import '../theme/app_assets.dart';
import '../theme/app_colors.dart';

/// 全 App 的页面底：奶油底 + 设计给的桃色渐变图。
///
/// 图是 864×1821 的竖版，手机竖屏用 `cover` 正好铺满；宽屏或平板会被裁切，
/// 但裁掉的只是边缘的柔光，不影响中间的奶油色。
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.canvas),
        Image.asset(
          AppAssets.background,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
        ),
        ?child,
      ],
    );
  }
}
