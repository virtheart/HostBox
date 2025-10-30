import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../models/server_model.dart';

/// 服务器指标卡片
class ServerMetricsCard extends StatelessWidget {
  final ServerStatsModel? metrics;
  final String? serverIp;
  final String? host;

  const ServerMetricsCard({
    super.key,
    this.metrics,
    this.serverIp,
    this.host,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题栏
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.dns_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '服务器状态',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (host != null)
                        Text(
                          host!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                // 状态指示器
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor().withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _getStatusColor(),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _getStatusText(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _getStatusColor(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // 服务器信息
          if (serverIp != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Row(
                children: [
                  const Icon(
                    Icons.computer_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'IP: $serverIp',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          
          // 指标展示
          if (metrics != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  // CPU 使用率
                  _buildMetricRow(
                    icon: Icons.memory_rounded,
                    label: 'CPU 使用率',
                    value: metrics!.cpuUsage ?? 0,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 16),
                  
                  // 内存使用率
                  _buildMetricRow(
                    icon: Icons.storage_rounded,
                    label: '内存使用率',
                    value: metrics!.memoryUsage ?? 0,
                    color: AppColors.magenta,
                  ),
                  const SizedBox(height: 16),
                  
                  // 磁盘使用率
                  _buildMetricRow(
                    icon: Icons.sd_storage_rounded,
                    label: '磁盘使用率',
                    value: metrics!.diskUsage ?? 0,
                    color: AppColors.orange,
                  ),
                  
                  // 运行时间
                  if (metrics!.uptime != null) ...[
                    const SizedBox(height: 16),
                    _buildUptimeRow(metrics!.uptime!),
                  ],
                ],
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 48,
                      color: AppColors.textSecondary.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '暂无服务器指标数据',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMetricRow({
    required IconData icon,
    required String label,
    required double value,
    required Color color,
  }) {
    final percentage = (value * 100).clamp(0.0, 100.0);
    final Color progressColor = _getProgressColor(percentage);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: progressColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value.clamp(0, 1),
            backgroundColor: AppColors.background,
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildUptimeRow(int uptimeSeconds) {
    final duration = Duration(seconds: uptimeSeconds);
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;

    String uptimeText;
    if (days > 0) {
      uptimeText = '$days 天 $hours 小时';
    } else if (hours > 0) {
      uptimeText = '$hours 小时 $minutes 分钟';
    } else {
      uptimeText = '$minutes 分钟';
    }

    return Row(
      children: [
        const Icon(Icons.timer_rounded, size: 18, color: AppColors.green),
        const SizedBox(width: 8),
        const Text(
          '运行时间',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const Spacer(),
        Text(
          uptimeText,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.green,
          ),
        ),
      ],
    );
  }

  Color _getProgressColor(double percentage) {
    if (percentage >= 90) {
      return AppColors.red;
    } else if (percentage >= 70) {
      return AppColors.orange;
    } else {
      return AppColors.green;
    }
  }

  Color _getStatusColor() {
    if (metrics?.status == null) {
      return AppColors.textSecondary;
    }
    // 根据 CPU 和内存使用率判断状态
    final cpu = (metrics?.cpuUsage ?? 0) * 100;
    final memory = (metrics?.memoryUsage ?? 0) * 100;
    
    if (cpu >= 90 || memory >= 90) {
      return AppColors.red;
    } else if (cpu >= 70 || memory >= 70) {
      return AppColors.orange;
    } else {
      return AppColors.green;
    }
  }

  String _getStatusText() {
    if (metrics == null) {
      return '离线';
    }
    
    final cpu = (metrics?.cpuUsage ?? 0) * 100;
    final memory = (metrics?.memoryUsage ?? 0) * 100;
    
    if (cpu >= 90 || memory >= 90) {
      return '高负载';
    } else if (cpu >= 70 || memory >= 70) {
      return '中负载';
    } else {
      return '正常';
    }
  }
}

