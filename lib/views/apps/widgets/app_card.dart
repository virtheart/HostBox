import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../widgets/common/index.dart';

/// 应用卡片组件
class AppCard extends StatelessWidget {
  final String name;
  final String status;
  final String type;
  final IconData icon;
  final Color color;
  
  const AppCard({
    super.key,
    required this.name,
    required this.status,
    required this.type,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isRunning = status.toLowerCase() == 'running';
    final statusColor = isRunning ? AppColors.green : AppColors.red;
    final statusText = isRunning ? '运行中' : '已停止';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('打开应用: $name'),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // 应用图标
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                // 应用信息
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          StatusBadge(
                            text: statusText,
                            color: statusColor,
                            useBreathing: isRunning,
                            dotSize: 6,
                            fontSize: 12,
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              type.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // 操作按钮
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'start',
                      child: Row(
                        children: [
                          Icon(Icons.play_arrow, size: 18),
                          SizedBox(width: 8),
                          Text('启动'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'stop',
                      child: Row(
                        children: [
                          Icon(Icons.stop, size: 18),
                          SizedBox(width: 8),
                          Text('停止'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'restart',
                      child: Row(
                        children: [
                          Icon(Icons.restart_alt, size: 18),
                          SizedBox(width: 8),
                          Text('重启'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 18, color: AppColors.red),
                          SizedBox(width: 8),
                          Text('删除', style: TextStyle(color: AppColors.red)),
                        ],
                      ),
                    ),
                  ],
                  onSelected: (value) {
                    // TODO: 处理操作
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('执行操作: $value'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

