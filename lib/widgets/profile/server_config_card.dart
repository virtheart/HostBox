import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';

/// 服务器配置卡片
class ServerConfigCard extends StatelessWidget {
  final UserDetailModel? userDetail;

  const ServerConfigCard({
    super.key,
    this.userDetail,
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
                    color: AppColors.geekblue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.settings_rounded,
                    color: AppColors.geekblue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    '服务器配置',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (userDetail != null) ...[
            const Divider(height: 1),

            // 内容区域 - 混合布局
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 服务器信息
                  _buildSectionTitle('服务器信息', AppColors.primary),
                  const SizedBox(height: 12),
                  
                  // IP 地址（全宽）
                  if (userDetail!.serverIp != null)
                    _buildFullWidthItem(
                      icon: Icons.computer_rounded,
                      label: '服务器 IP',
                      value: userDetail!.serverIp!,
                      color: AppColors.primary,
                    ),
                  
                  // 域名（全宽）
                  if (userDetail!.host != null)
                    _buildFullWidthItem(
                      icon: Icons.language_rounded,
                      label: '主机域名',
                      value: userDetail!.host!,
                      color: AppColors.cyan,
                    ),
                  
                  // HTTPS 和证书类型（2列网格）
                  const SizedBox(height: 4),
                  _buildConfigGrid([
                    _ConfigItemData(
                      icon: Icons.lock_rounded,
                      label: 'HTTPS',
                      value: userDetail!.https == true ? '已启用' : '未启用',
                      color: userDetail!.https == true ? AppColors.green : AppColors.orange,
                      valueColor: userDetail!.https == true ? AppColors.green : AppColors.orange,
                    ),
                    if (userDetail!.certificateType != null)
                      _ConfigItemData(
                        icon: Icons.verified_user_rounded,
                        label: '证书类型',
                        value: _getCertificateTypeText(userDetail!.certificateType!),
                        color: AppColors.purple,
                      ),
                  ]),
                  
                  // Let's Encrypt 邮箱（如果有，全宽显示）
                  if (userDetail!.letsEncryptEmail != null) ...[
                    const SizedBox(height: 4),
                    _buildFullWidthItem(
                      icon: Icons.email_rounded,
                      label: 'Let\'s Encrypt 邮箱',
                      value: userDetail!.letsEncryptEmail!,
                      color: AppColors.magenta,
                    ),
                  ],
                  
                  const SizedBox(height: 20),
                  
                  // 系统设置
                  _buildSectionTitle('清理设置', AppColors.orange),
                  const SizedBox(height: 12),
                  
                  // 所有清理设置使用2列网格
                  _buildConfigGrid([
                    _ConfigItemData(
                      icon: Icons.cleaning_services_rounded,
                      label: 'Docker 清理',
                      value: userDetail!.enableDockerCleanup == true ? '已启用' : '未启用',
                      color: AppColors.green,
                      valueColor: userDetail!.enableDockerCleanup == true ? AppColors.green : AppColors.textSecondary,
                    ),
                    if (userDetail!.logCleanupCron != null)
                      _ConfigItemData(
                        icon: Icons.schedule_rounded,
                        label: '日志清理',
                        value: '每日执行',
                        color: AppColors.cyan,
                      ),
                    _ConfigItemData(
                      icon: Icons.apps_rounded,
                      label: '应用缓存',
                      value: userDetail!.cleanupCacheApplications == true ? '已启用' : '未启用',
                      color: AppColors.purple,
                      valueColor: userDetail!.cleanupCacheApplications == true ? AppColors.green : AppColors.textSecondary,
                    ),
                    _ConfigItemData(
                      icon: Icons.preview_rounded,
                      label: '预览缓存',
                      value: userDetail!.cleanupCacheOnPreviews == true ? '已启用' : '未启用',
                      color: AppColors.magenta,
                      valueColor: userDetail!.cleanupCacheOnPreviews == true ? AppColors.green : AppColors.textSecondary,
                    ),
                    _ConfigItemData(
                      icon: Icons.layers_rounded,
                      label: 'Compose 缓存',
                      value: userDetail!.cleanupCacheOnCompose == true ? '已启用' : '未启用',
                      color: AppColors.geekblue,
                      valueColor: userDetail!.cleanupCacheOnCompose == true ? AppColors.green : AppColors.textSecondary,
                    ),
                  ]),
                ],
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.all(32),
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
                      '暂无服务器配置信息',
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

  Widget _buildSectionTitle(String title, Color color) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildFullWidthItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigGrid(List<_ConfigItemData> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) => _buildCompactConfigItem(item, itemWidth)).toList(),
        );
      },
    );
  }

  Widget _buildCompactConfigItem(_ConfigItemData data, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: data.color.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              data.icon,
              size: 16,
              color: data.color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  data.label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  data.value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: data.valueColor ?? AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getCertificateTypeText(String type) {
    switch (type.toLowerCase()) {
      case 'letsencrypt':
        return 'Let\'s Encrypt';
      case 'selfsigned':
        return 'Self-Signed';
      case 'custom':
        return 'Custom';
      default:
        return type;
    }
  }
}

/// 配置项数据模型
class _ConfigItemData {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color? valueColor;

  _ConfigItemData({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.valueColor,
  });
}

