import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import 'breathing_dot.dart';

/// 状态标签组件
/// 
/// 用于显示运行状态，支持呼吸灯效果
class StatusBadge extends StatelessWidget {
  /// 状态文字
  final String text;
  
  /// 状态颜色
  final Color color;
  
  /// 是否使用呼吸灯效果
  final bool useBreathing;
  
  /// 圆点大小
  final double dotSize;
  
  /// 文字大小
  final double fontSize;
  
  /// 是否显示圆角背景
  final bool showBackground;
  
  const StatusBadge({
    super.key,
    required this.text,
    required this.color,
    this.useBreathing = false,
    this.dotSize = 6,
    this.fontSize = 13,
    this.showBackground = false,
  });
  
  /// 工厂构造函数：运行中状态
  factory StatusBadge.running({
    String? text,
    double dotSize = 6,
    double fontSize = 13,
    bool showBackground = false,
  }) {
    return StatusBadge(
      text: text ?? 'status_running'.tr,
      color: AppColors.green,
      useBreathing: true,
      dotSize: dotSize,
      fontSize: fontSize,
      showBackground: showBackground,
    );
  }
  
  /// 工厂构造函数：已停止状态
  factory StatusBadge.stopped({
    String? text,
    double dotSize = 6,
    double fontSize = 13,
    bool showBackground = false,
  }) {
    return StatusBadge(
      text: text ?? 'status_stopped'.tr,
      color: AppColors.textSecondary,
      useBreathing: false,
      dotSize: dotSize,
      fontSize: fontSize,
      showBackground: showBackground,
    );
  }
  
  /// 工厂构造函数：已创建状态
  factory StatusBadge.created({
    String? text,
    double dotSize = 6,
    double fontSize = 13,
    bool showBackground = false,
  }) {
    return StatusBadge(
      text: text ?? 'status_created'.tr,
      color: AppColors.cyan,
      useBreathing: false,
      dotSize: dotSize,
      fontSize: fontSize,
      showBackground: showBackground,
    );
  }
  
  /// 工厂构造函数：已暂停状态
  factory StatusBadge.paused({
    String? text,
    double dotSize = 6,
    double fontSize = 13,
    bool showBackground = false,
  }) {
    return StatusBadge(
      text: text ?? 'status_paused'.tr,
      color: AppColors.orange,
      useBreathing: false,
      dotSize: dotSize,
      fontSize: fontSize,
      showBackground: showBackground,
    );
  }
  
  /// 工厂构造函数：空闲状态
  factory StatusBadge.idle({
    String? text,
    double dotSize = 6,
    double fontSize = 13,
    bool showBackground = false,
  }) {
    return StatusBadge(
      text: text ?? 'status_unknown'.tr,
      color: AppColors.textDisabled,
      useBreathing: false,
      dotSize: dotSize,
      fontSize: fontSize,
      showBackground: showBackground,
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 圆点或呼吸灯
        if (useBreathing)
          BreathingDot(
            color: color,
            size: dotSize,
          )
        else
          Container(
            width: dotSize + 2,
            height: dotSize + 2,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        const SizedBox(width: 6),
        // 状态文字
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
    
    if (showBackground) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
          ),
        ),
        child: content,
      );
    }
    
    return content;
  }
}

