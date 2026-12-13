import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'app_background.dart';

/// 占位页的公共骨架：统一背景 + 居中的大标题、一行说明、一个"待接入"胶囊。
///
/// 页面本身是 [StatefulWidget] 且带一个自增计数 —— 切 Tab 再切回来数字不归零，
/// 直观验证针孔切换把页面 State 保住了。
class PlaceholderView extends StatefulWidget {
  const PlaceholderView({super.key, required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  State<PlaceholderView> createState() => _PlaceholderViewState();
}

class _PlaceholderViewState extends State<PlaceholderView> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: SafeArea(
        bottom: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.hint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 30),
                _SkeletonPill(
                  count: _taps,
                  onTap: () => setState(() => _taps++),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 半透明白胶囊：说明这页还是骨架；点一下加一，用来确认切页后状态还在。
class _SkeletonPill extends StatelessWidget {
  const _SkeletonPill({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x14000000)),
        ),
        child: Text(
          '骨架页 · 数据待接入 · $count',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}
