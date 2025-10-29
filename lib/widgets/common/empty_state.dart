import 'package:flutter/material.dart';
import '../../config/app_colors.dart';

/// 空状态组件
/// 
/// 用于显示列表为空时的提示信息
class EmptyState extends StatelessWidget {
  /// 图标
  final IconData icon;
  
  /// 提示文字
  final String message;
  
  /// 描述文字（可选）
  final String? description;
  
  /// 图标大小
  final double iconSize;
  
  /// 操作按钮（可选）
  final Widget? action;
  
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.description,
    this.iconSize = 64,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: iconSize,
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description!,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

