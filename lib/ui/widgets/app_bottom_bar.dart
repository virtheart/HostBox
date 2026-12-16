import 'package:material_ui/material_ui.dart';

import '../navigation/app_tab.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';

/// 底部导航：黑色胶囊轨道 + 橙色椭圆选中态 + 右侧同尺寸的 AI 按钮。
///
/// 沿用箱记那套手法：未选中是正圆只露图标，选中在圆形基础上横向"长"成胶囊并露出文字；
/// AI 是另一类动作（不是 Tab），所以放在轨道外面，直径和其它圆保持一致。
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.current,
    required this.onSelected,
    required this.onAi,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelected;
  final VoidCallback onAi;

  /// 配色统一来自 [AppColors]，这里只留尺寸。
  static const trackColor = AppColors.track;
  static const idleBubbleColor = AppColors.trackBubble;
  static const accent = AppColors.accent;
  static const inkOnAccent = AppColors.onAccent;

  /// 所有圆同一个直径；选中态不写死宽度，由内容（图标 + 文字 + 内边距）自己撑开。
  static const circleSize = 46.0;
  static const trackPadding = 4.0;
  static const trackHeight = circleSize + trackPadding * 2;
  static const aiSize = circleSize;
  static const gap = 10.0;

  /// 底栏本身占用的高度（不含系统底部安全区）：轨道高度 + 底部 8 间隙。
  static const double occupiedHeight = trackHeight + 8;

  /// 可滚动页面底部为底栏预留的总距离：底栏高度 + 16 呼吸间距。
  static const double contentBottomInset = occupiedHeight + 16;
  // 约 78，与项目页列表的底部留白保持一致。

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: SizedBox(
        height: trackHeight,
        // 轨道按内容收窄（不拉满整行）整体居中；选中项变宽时轨道跟着长。
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: trackColor,
                    borderRadius: BorderRadius.circular(trackHeight / 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x2E000000),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(trackPadding),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final tab in AppTab.values) ...[
                          _TabItem(
                            tab: tab,
                            selected: tab == current,
                            onTap: () => onSelected(tab),
                          ),
                          if (tab != AppTab.values.last)
                            const SizedBox(width: 4),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: gap),
                _AiButton(onTap: onAi),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 单个 Tab：未选中是正圆只有图标，选中横向长成胶囊并带文字。
///
/// 宽度、文字、间距、颜色全部由同一个进度 t 驱动 —— 容器宽就是内容宽，
/// 胶囊永远在自己的盒子里，不会像只动外框那样把内容溢出到轨道外面去。
/// 选中宽度由 [TextPainter] 量出文字实际宽度后算出，仍然自适应内容。
class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  /// 选中态左右内边距（胶囊多出来的空气）。
  static const _pad = 18.0;
  static const _iconSize = 20.0;
  static const _iconGap = 8.0;

  static const _labelStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppBottomBar.inkOnAccent,
    letterSpacing: 0.2,
  );

  static double _measure(BuildContext context, String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: _labelStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = painter.width;
    painter.dispose();
    return w;
  }

  @override
  Widget build(BuildContext context) {
    // 选中时的完整宽度：内边距 + 图标 + 间距 + 文字。
    final expanded =
        _pad * 2 + _iconSize + _iconGap + _measure(context, tab.label);
    final collapsed = AppBottomBar.circleSize;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: selected ? 1 : 0),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final width = collapsed + (expanded - collapsed) * t;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: width,
            height: AppBottomBar.circleSize,
            decoration: BoxDecoration(
              color: Color.lerp(
                AppBottomBar.idleBubbleColor,
                AppBottomBar.accent,
                t,
              ),
              borderRadius: BorderRadius.circular(AppBottomBar.circleSize / 2),
            ),
            // 内容裁在胶囊形状里：动画中途也不会盖住邻居或漏到轨道外。
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppBottomBar.circleSize / 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(
                    selected ? tab.activeIcon : tab.icon,
                    size: _iconSize,
                    color: Color.lerp(
                      const Color(0xE6FFFFFF),
                      AppBottomBar.inkOnAccent,
                      t,
                    ),
                  ),
                  SizedBox(width: _iconGap * t),
                  // 文字宽度跟着 t 展开（从中心向两侧长），同时淡入。
                  ClipRect(
                    child: Align(
                      widthFactor: t,
                      alignment: Alignment.center,
                      child: Opacity(
                        opacity: Curves.easeIn.transform(t),
                        child: Text(
                          tab.label,
                          style: _labelStyle,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// AI 入口：和 Tab 圆同尺寸，暖橙常亮，按下时轻微回弹。
class _AiButton extends StatefulWidget {
  const _AiButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_AiButton> createState() => _AiButtonState();
}

class _AiButtonState extends State<_AiButton> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: Container(
          width: AppBottomBar.aiSize,
          height: AppBottomBar.aiSize,
          decoration: const BoxDecoration(
            color: AppBottomBar.accent,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.accentSoft,
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: const AppIcon(
            AppIcons.aiChat,
            size: 21,
            color: AppBottomBar.inkOnAccent,
          ),
        ),
      ),
    );
  }
}
