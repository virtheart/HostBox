import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../widgets/common/index.dart';

/// 数据库卡片组件
class DatabaseCard extends StatelessWidget {
  final String name;
  final String instance;
  final String version;
  final String status;
  final String type;
  final Color color;
  final IconData icon;
  
  const DatabaseCard({
    super.key,
    required this.name,
    required this.instance,
    required this.version,
    required this.status,
    required this.type,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isRunning = status.toLowerCase() == 'running';
    final statusColor = isRunning ? AppColors.green : AppColors.red;
    final statusText = isRunning ? 'status_running'.tr : 'status_stopped'.tr;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 12,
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
                content: Text('${'msg_open_database'.tr}: $instance'),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    // 数据库图标
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            color.withValues(alpha: 0.8),
                            color.withValues(alpha: 0.6),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    // 数据库信息
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.getTextPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            instance,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.getTextSecondary(context).withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 版本标签
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: color.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        'v$version',
                        style: TextStyle(
                          fontSize: 11,
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // 分隔线
                Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.1),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // 底部信息
                Row(
                  children: [
                    StatusBadge(
                      text: statusText,
                      color: statusColor,
                      useBreathing: isRunning,
                      dotSize: 6,
                      fontSize: 12,
                    ),
                    const Spacer(),
                    // 操作按钮
                    _buildActionButton(Icons.terminal, 'action_terminal'.tr, () {}),
                    const SizedBox(width: 8),
                    _buildActionButton(Icons.settings, 'action_settings'.tr, () {}),
                    const SizedBox(width: 8),
                    _buildActionButton(Icons.more_vert, 'action_more'.tr, () {}),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.textSecondary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Builder(
            builder: (context) => Icon(
              icon,
              size: 18,
              color: AppColors.getTextSecondary(context),
            ),
          ),
        ),
      ),
    );
  }
}

