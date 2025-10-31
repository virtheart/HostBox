import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../models/user_model.dart';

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
        color: AppColors.getSurface(context),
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
                Expanded(
                  child: Text(
                    'server_config_title'.tr,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimary(context),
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
                  _buildSectionTitle(context, 'server_config_info'.tr, AppColors.primary),
                  const SizedBox(height: 12),
                  
                  // IP 地址（全宽）
                  if (userDetail!.serverIp != null)
                    _buildFullWidthItem(
                      context: context,
                      icon: Icons.computer_rounded,
                      label: 'server_config_ip'.tr,
                      value: userDetail!.serverIp!,
                      color: AppColors.primary,
                    ),
                  
                  // 域名（全宽）
                  if (userDetail!.host != null)
                    _buildFullWidthItem(
                      context: context,
                      icon: Icons.language_rounded,
                      label: 'server_config_host'.tr,
                      value: userDetail!.host!,
                      color: AppColors.cyan,
                    ),
                  
                  // HTTPS 和证书类型（2列网格）
                  const SizedBox(height: 4),
                  _buildConfigGrid(context, [
                    _ConfigItemData(
                      icon: Icons.lock_rounded,
                      label: 'server_config_https'.tr,
                      value: userDetail!.https == true ? 'server_config_https_enabled'.tr : 'server_config_https_disabled'.tr,
                      color: userDetail!.https == true ? AppColors.green : AppColors.orange,
                      valueColor: userDetail!.https == true ? AppColors.green : AppColors.orange,
                    ),
                    if (userDetail!.certificateType != null)
                      _ConfigItemData(
                        icon: Icons.verified_user_rounded,
                        label: 'server_config_certificate'.tr,
                        value: _getCertificateTypeText(userDetail!.certificateType!),
                        color: AppColors.purple,
                      ),
                  ]),
                  
                  // Let's Encrypt 邮箱（如果有，全宽显示）
                  if (userDetail!.letsEncryptEmail != null) ...[
                    const SizedBox(height: 4),
                    _buildFullWidthItem(
                      context: context,
                      icon: Icons.email_rounded,
                      label: 'server_config_letsencrypt_email'.tr,
                      value: userDetail!.letsEncryptEmail!,
                      color: AppColors.magenta,
                    ),
                  ],
                  
                  const SizedBox(height: 20),
                  
                  // 系统设置
                  _buildSectionTitle(context, 'server_config_cleanup'.tr, AppColors.orange),
                  const SizedBox(height: 12),
                  
                  // 所有清理设置使用2列网格
                  _buildConfigGrid(context, [
                    _ConfigItemData(
                      icon: Icons.cleaning_services_rounded,
                      label: 'server_config_docker_cleanup'.tr,
                      value: userDetail!.enableDockerCleanup == true ? 'server_config_enabled'.tr : 'server_config_disabled'.tr,
                      color: AppColors.green,
                      valueColor: userDetail!.enableDockerCleanup == true ? AppColors.green : AppColors.textSecondary,
                    ),
                    if (userDetail!.logCleanupCron != null)
                      _ConfigItemData(
                        icon: Icons.schedule_rounded,
                        label: 'server_config_log_cleanup'.tr,
                        value: 'server_config_daily'.tr,
                        color: AppColors.cyan,
                      ),
                    _ConfigItemData(
                      icon: Icons.apps_rounded,
                      label: 'server_config_app_cache'.tr,
                      value: userDetail!.cleanupCacheApplications == true ? 'server_config_enabled'.tr : 'server_config_disabled'.tr,
                      color: AppColors.purple,
                      valueColor: userDetail!.cleanupCacheApplications == true ? AppColors.green : AppColors.textSecondary,
                    ),
                    _ConfigItemData(
                      icon: Icons.preview_rounded,
                      label: 'server_config_preview_cache'.tr,
                      value: userDetail!.cleanupCacheOnPreviews == true ? 'server_config_enabled'.tr : 'server_config_disabled'.tr,
                      color: AppColors.magenta,
                      valueColor: userDetail!.cleanupCacheOnPreviews == true ? AppColors.green : AppColors.textSecondary,
                    ),
                    _ConfigItemData(
                      icon: Icons.layers_rounded,
                      label: 'server_config_compose_cache'.tr,
                      value: userDetail!.cleanupCacheOnCompose == true ? 'server_config_enabled'.tr : 'server_config_disabled'.tr,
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
                      color: AppColors.getTextSecondary(context).withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'server_config_no_data'.tr,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.getTextSecondary(context),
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

  Widget _buildSectionTitle(BuildContext context, String title, Color color) {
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
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.getTextPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildFullWidthItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.getBackground(context),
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
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.getTextSecondary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.getTextPrimary(context),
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

  Widget _buildConfigGrid(BuildContext context, List<_ConfigItemData> items) {
    return LayoutBuilder(
      builder: (builderContext, constraints) {
        final itemWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) => _buildCompactConfigItem(context, item, itemWidth)).toList(),
        );
      },
    );
  }

  Widget _buildCompactConfigItem(BuildContext context, _ConfigItemData data, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.getBackground(context),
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
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.getTextSecondary(context),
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
                    color: data.valueColor ?? AppColors.getTextPrimary(context),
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

