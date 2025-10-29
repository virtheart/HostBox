import 'package:flutter/material.dart';

/// 动画列表项包装器
/// 
/// 为列表项添加进入动画（淡入+上滑）
class AnimatedListItem extends StatelessWidget {
  /// 列表项索引
  final int index;
  
  /// 动画控制器
  final AnimationController animation;
  
  /// 延迟系数（每项延迟的增量）
  final double delayFactor;
  
  /// 最大动画项数（超过此数量的项不应用动画）
  final int maxAnimatedItems;
  
  /// 子组件
  final Widget child;
  
  const AnimatedListItem({
    super.key,
    required this.index,
    required this.animation,
    required this.child,
    this.delayFactor = 0.15,
    this.maxAnimatedItems = 5,
  });

  @override
  Widget build(BuildContext context) {
    // 限制最多只对前几个项应用动画效果
    if (index >= maxAnimatedItems) {
      return child;
    }
    
    final delay = index * delayFactor;
    
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final progress = (animation.value - delay) / (1.0 - delay);
        final animationValue = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, 50 * (1 - animationValue)),
          child: Opacity(
            opacity: animationValue,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

