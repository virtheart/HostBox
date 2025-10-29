import 'package:flutter/material.dart';

/// 呼吸灯效果组件
/// 
/// 用于显示运行状态的动态指示器
/// 包含中心圆点和三层连续扩散的波纹效果
class BreathingDot extends StatefulWidget {
  /// 颜色
  final Color color;
  
  /// 圆点大小
  final double size;
  
  const BreathingDot({
    super.key,
    required this.color,
    this.size = 6,
  });

  @override
  State<BreathingDot> createState() => _BreathingDotState();
}

class _BreathingDotState extends State<BreathingDot> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // 初始化呼吸灯动画（单向循环，4秒周期）
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // 动画值：0 -> 1（单向循环）
        final value = _controller.value;
        
        // 创建多个连续的波纹，确保无缝循环
        // 每个波纹扩散时间为半个周期，每隔1/3周期发射一个
        final waves = <Widget>[];
        
        for (int i = 0; i < 3; i++) {
          // 每个波纹的启动偏移量（每隔1/3发射一个）
          final offset = i * 0.33;
          // 计算当前波纹的进度（使用模运算处理循环）
          final adjustedValue = (value + offset) % 1.0;
          // 每个波纹扩散时间为半个周期，所以乘以2
          final progress = adjustedValue * 2;
          
          // 只显示进度在0-1之间的波纹（正在扩散的波纹）
          if (progress <= 1.0) {
            waves.add(
              _buildWaveCircle(
                size: widget.size,
                progress: progress,
                color: widget.color,
              ),
            );
          }
        }
        
        return SizedBox(
          width: widget.size * 2.5,
          height: widget.size * 2.5,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ...waves,
              // 中心实心圆点
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.5),
                      blurRadius: 2,
                      spreadRadius: 0.5,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 构建单个波纹圆圈
  Widget _buildWaveCircle({
    required double size,
    required double progress,
    required Color color,
  }) {
    // 从中心(1.0)扩散到外围(2.5)
    final scale = 1.0 + (1.5 * progress);
    // 透明度从0.6逐渐降到0
    final opacity = 0.6 * (1 - progress);
    
    return Transform.scale(
      scale: scale,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: opacity),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

