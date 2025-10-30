import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../models/deployment_model.dart';
import '../../widgets/common/breathing_dot.dart';

/// 部署详情页
class DeploymentDetailPage extends StatelessWidget {
  const DeploymentDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 从路由参数获取部署数据
    final DeploymentModel deployment = Get.arguments as DeploymentModel;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _getStatusColor(deployment.status).withValues(alpha: 0.08),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 顶部导航栏
              _buildHeader(deployment),
              const SizedBox(height: 16),
              // 详情内容
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 状态卡片
                      _buildStatusCard(deployment),
                      const SizedBox(height: 16),
                      // 时间信息
                      _buildTimeInfo(deployment),
                      const SizedBox(height: 16),
                      // 其他信息
                      _buildOtherInfo(deployment),
                      const SizedBox(height: 100), // 底部留白
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建顶部导航栏（与项目详情页风格一致）
  Widget _buildHeader(DeploymentModel deployment) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          // 返回按钮
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          
          // 标题和描述（居中）
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  deployment.title ?? 'Unknown',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'deployment_details'.tr,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          
          // 查看日志按钮
          if (deployment.logPath != null)
            _buildViewLogButton(deployment),
        ],
      ),
    );
  }
  
  /// 构建查看日志按钮
  Widget _buildViewLogButton(DeploymentModel deployment) {
    return GestureDetector(
      onTap: () => _showLogsDialog(deployment),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: AppColors.purple.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.article_outlined,
              size: 18,
              color: Colors.white,
            ),
            SizedBox(width: 6),
            Text(
              '日志',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  /// 跳转到日志页面
  void _showLogsDialog(DeploymentModel deployment) {
    Get.toNamed('/deployment-log', arguments: deployment);
  }

  /// 构建状态卡片
  Widget _buildStatusCard(DeploymentModel deployment) {
    final statusColor = _getStatusColor(deployment.status);
    final statusIcon = _getStatusIcon(deployment.status);
    final showBreathingDot = _showBreathingDot(deployment.status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            statusColor.withValues(alpha: 0.1),
            statusColor.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // 状态图标
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(statusIcon, color: statusColor, size: 32),
          ),
          const SizedBox(height: 16),
          // 状态文字
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (showBreathingDot)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: BreathingDot(
                    color: statusColor,
                    size: 8,
                  ),
                ),
              Text(
                deployment.statusTextKey.tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            deployment.getRelativeTimeCount() > 0
                ? deployment.getRelativeTimeKey().trParams(
                    {'count': '${deployment.getRelativeTimeCount()}'})
                : deployment.getRelativeTimeKey().tr,
            style: TextStyle(
              fontSize: 13,
              color: statusColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建时间信息
  Widget _buildTimeInfo(DeploymentModel deployment) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'time_information'.tr,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          // 创建时间
          _buildInfoRow(
            Icons.schedule,
            'created_at'.tr,
            _formatDateTime(deployment.createdAt),
          ),
          if (deployment.finishedAt != null) ...[
            const SizedBox(height: 12),
            // 完成时间
            _buildInfoRow(
              Icons.check_circle_outline,
              'finished_at'.tr,
              _formatDateTime(deployment.finishedAt),
            ),
            const SizedBox(height: 12),
            // 耗时
            _buildInfoRow(
              Icons.timer_outlined,
              'duration'.tr,
              _calculateDuration(deployment.createdAt, deployment.finishedAt),
            ),
          ],
        ],
      ),
    );
  }

  /// 构建其他信息
  Widget _buildOtherInfo(DeploymentModel deployment) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'other_information'.tr,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          // 部署 ID
          _buildInfoRow(
            Icons.fingerprint,
            'deployment_id'.tr,
            deployment.deploymentId ?? 'N/A',
          ),
          if (deployment.applicationId != null) ...[
            const SizedBox(height: 12),
            _buildInfoRow(
              Icons.apps,
              'application_id'.tr,
              deployment.applicationId!,
            ),
          ],
          if (deployment.logPath != null) ...[
            const SizedBox(height: 12),
            _buildInfoRow(
              Icons.description_outlined,
              'log_path'.tr,
              deployment.logPath!,
            ),
          ],
        ],
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 格式化时间
  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'N/A';
    return '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}:${dateTime.second.toString().padLeft(2, '0')}';
  }

  /// 计算耗时
  String _calculateDuration(DateTime? start, DateTime? end) {
    if (start == null || end == null) return 'N/A';
    final duration = end.difference(start);
    
    if (duration.inSeconds < 60) {
      return '${duration.inSeconds} ${'seconds'.tr}';
    } else if (duration.inMinutes < 60) {
      return '${duration.inMinutes} ${'minutes'.tr} ${duration.inSeconds % 60} ${'seconds'.tr}';
    } else {
      final hours = duration.inHours;
      final minutes = duration.inMinutes % 60;
      final seconds = duration.inSeconds % 60;
      return '$hours ${'hours'.tr} $minutes ${'minutes'.tr} $seconds ${'seconds'.tr}';
    }
  }

  /// 根据状态获取颜色
  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'done':
        return AppColors.green;
      case 'running':
        return AppColors.orange;
      case 'error':
      case 'failed':
        return AppColors.red;
      case 'cancelled':
      case 'canceled':
        return AppColors.textSecondary;
      default:
        return AppColors.textSecondary;
    }
  }

  /// 根据状态获取图标
  IconData _getStatusIcon(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'done':
        return Icons.check_circle;
      case 'running':
        return Icons.sync;
      case 'error':
      case 'failed':
        return Icons.error;
      case 'cancelled':
      case 'canceled':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  /// 是否显示呼吸灯
  bool _showBreathingDot(String? status) {
    final statusLower = status?.toLowerCase();
    return statusLower == 'running' || statusLower == 'done';
  }
}

