import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import 'widgets/metric_card.dart';
import 'widgets/server_overview_card.dart';

/// 监控页面
class MonitorPage extends StatelessWidget {
  const MonitorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.cyan.withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 页面标题
              Text(
                'monitor_title'.tr,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              
              // 服务器监控概览卡片
              const ServerOverviewCard(),
              const SizedBox(height: 16),
              
              // CPU 使用率
              MetricCard(
                title: 'monitor_cpu_usage'.tr,
                value: '45%',
                progress: 0.45,
                color: AppColors.cyan,
                icon: Icons.memory,
              ),
              const SizedBox(height: 12),
              
              // 内存使用
              MetricCard(
                title: 'monitor_memory_usage'.tr,
                value: '6.2 GB / 16 GB',
                progress: 0.39,
                color: AppColors.purple,
                icon: Icons.storage,
              ),
              const SizedBox(height: 12),
              
              // 磁盘使用
              MetricCard(
                title: 'monitor_disk_usage'.tr,
                value: '128 GB / 500 GB',
                progress: 0.26,
                color: AppColors.orange,
                icon: Icons.disc_full,
              ),
              const SizedBox(height: 12),
              
              // 网络流量
              MetricCard(
                title: 'monitor_network_traffic'.tr,
                value: '↑ 12.5 MB/s · ↓ 8.2 MB/s',
                progress: 0.0,
                color: AppColors.green,
                icon: Icons.network_check,
                showProgress: false,
              ),
              const SizedBox(height: 16),
              
              // 容器统计标题
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'monitor_container_stats'.tr,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      // TODO: 跳转到容器列表
                    },
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: Text('view_all'.tr),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // 容器统计卡片
              _buildContainerStats(),
              
              const SizedBox(height: 100), // 底部导航栏空间
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContainerStats() {
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            Icons.play_circle,
            '6',
            'monitor_container_running'.tr,
            AppColors.green,
          ),
          _buildStatDivider(),
          _buildStatItem(
            Icons.stop_circle,
            '2',
            'monitor_container_stopped'.tr,
            AppColors.red,
          ),
          _buildStatDivider(),
          _buildStatItem(
            Icons.pause_circle,
            '0',
            'monitor_container_paused'.tr,
            AppColors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String count, String label, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          count,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 60,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            AppColors.textSecondary.withValues(alpha: 0.2),
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}
