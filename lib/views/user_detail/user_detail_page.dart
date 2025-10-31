import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';

/// 用户详情页面
class UserDetailPage extends StatelessWidget {
  final UserModel userModel;

  const UserDetailPage({
    super.key,
    required this.userModel,
  });

  @override
  Widget build(BuildContext context) {
    final user = userModel.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('profile_basic_info'.tr),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 用户头像和基本信息
          _buildUserHeader(user),
          const SizedBox(height: 24),

          // 基本信息卡片
          _buildInfoCard(
            title: 'profile_basic_info'.tr,
            children: [
              _buildInfoRow('profile_username'.tr, user?.name ?? '-'),
              _buildInfoRow('profile_email'.tr, user?.email ?? '-'),
              _buildInfoRow('profile_role'.tr, _getRoleText(userModel.role)),
              _buildInfoRow(
                'profile_email_verified'.tr,
                user?.emailVerified == true ? 'profile_verified'.tr : 'profile_not_verified'.tr,
                valueColor: user?.emailVerified == true ? AppColors.green : AppColors.orange,
              ),
              _buildInfoRow(
                'profile_two_factor'.tr,
                user?.twoFactorEnabled == true ? 'profile_enabled'.tr : 'profile_disabled'.tr,
                valueColor: user?.twoFactorEnabled == true ? AppColors.green : AppColors.red,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 服务器信息
          _buildInfoCard(
            title: 'profile_server_info'.tr,
            children: [
              _buildInfoRow('profile_server_ip'.tr, user?.serverIp ?? '-'),
              _buildInfoRow('profile_host'.tr, user?.host ?? '-'),
              _buildInfoRow('profile_https'.tr, user?.https == true ? 'profile_enabled'.tr : 'profile_disabled'.tr),
              _buildInfoRow('profile_certificate_type'.tr, user?.certificateType ?? '-'),
              if (user?.letsEncryptEmail != null)
                _buildInfoRow('profile_certificate_email'.tr, user!.letsEncryptEmail!),
            ],
          ),
          const SizedBox(height: 16),

          // 权限信息
          _buildInfoCard(
            title: 'profile_permissions'.tr,
            children: [
              _buildPermissionRow('permission_create_projects'.tr, userModel.canCreateProjects),
              _buildPermissionRow('permission_create_services'.tr, userModel.canCreateServices),
              _buildPermissionRow('permission_delete_projects'.tr, userModel.canDeleteProjects),
              _buildPermissionRow('permission_delete_services'.tr, userModel.canDeleteServices),
              _buildPermissionRow('permission_access_docker'.tr, userModel.canAccessToDocker),
              _buildPermissionRow('permission_access_api'.tr, userModel.canAccessToAPI),
              _buildPermissionRow('permission_access_ssh_keys'.tr, userModel.canAccessToSSHKeys),
              _buildPermissionRow('permission_access_git_providers'.tr, userModel.canAccessToGitProviders),
              _buildPermissionRow('permission_access_traefik'.tr, userModel.canAccessToTraefikFiles),
              _buildPermissionRow('permission_create_environments'.tr, userModel.canCreateEnvironments),
              _buildPermissionRow('permission_delete_environments'.tr, userModel.canDeleteEnvironments),
            ],
          ),
          const SizedBox(height: 16),

          // API Keys
          if (user?.apiKeys != null && user!.apiKeys!.isNotEmpty)
            _buildInfoCard(
              title: 'api_keys'.tr,
              children: user.apiKeys!.map((apiKey) {
                return _buildApiKeyItem(context, apiKey);
              }).toList(),
            ),
          const SizedBox(height: 16),

          // 系统设置
          _buildInfoCard(
            title: 'profile_system_settings'.tr,
            children: [
              _buildInfoRow(
                'profile_docker_cleanup'.tr,
                user?.enableDockerCleanup == true ? 'profile_enabled'.tr : 'profile_disabled'.tr,
                valueColor: user?.enableDockerCleanup == true ? AppColors.green : AppColors.textSecondary,
              ),
              if (user?.logCleanupCron != null)
                _buildInfoRow('profile_log_cleanup'.tr, user!.logCleanupCron!),
              _buildInfoRow(
                'server_config_app_cache'.tr,
                user?.cleanupCacheApplications == true ? 'profile_enabled'.tr : 'profile_disabled'.tr,
                valueColor: user?.cleanupCacheApplications == true ? AppColors.green : AppColors.textSecondary,
              ),
              _buildInfoRow(
                'server_config_preview_cache'.tr,
                user?.cleanupCacheOnPreviews == true ? 'profile_enabled'.tr : 'profile_disabled'.tr,
                valueColor: user?.cleanupCacheOnPreviews == true ? AppColors.green : AppColors.textSecondary,
              ),
              _buildInfoRow(
                'server_config_compose_cache'.tr,
                user?.cleanupCacheOnCompose == true ? 'profile_enabled'.tr : 'profile_disabled'.tr,
                valueColor: user?.cleanupCacheOnCompose == true ? AppColors.green : AppColors.textSecondary,
              ),
              _buildInfoRow(
                'profile_paid_features'.tr,
                user?.enablePaidFeatures == true ? 'profile_enabled'.tr : 'profile_disabled'.tr,
                valueColor: user?.enablePaidFeatures == true ? AppColors.green : AppColors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserHeader(UserDetailModel? user) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.9),
            AppColors.geekblue.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.6),
                width: 3,
              ),
            ),
            child: const Icon(Icons.person_rounded, size: 40, color: Colors.white),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? '用户',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user?.email ?? '',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionRow(String label, bool? hasPermission) {
    final isGranted = hasPermission ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            isGranted ? Icons.check_circle : Icons.cancel,
            size: 20,
            color: isGranted ? AppColors.green : AppColors.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApiKeyItem(BuildContext context, ApiKeyModel apiKey) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.border,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  apiKey.name ?? 'API Key',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: apiKey.enabled == true ? AppColors.green : AppColors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  apiKey.enabled == true ? 'api_key_enabled'.tr : 'api_key_disabled'.tr,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (apiKey.start != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${apiKey.start}...',
                    style: const TextStyle(
                      fontSize: 13,
                      fontFamily: 'monospace',
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () {
                    if (apiKey.key != null) {
                      Clipboard.setData(ClipboardData(text: apiKey.key!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('api_key_copied'.tr)),
                      );
                    }
                  },
                ),
              ],
            ),
          if (apiKey.requestCount != null)
            Text(
              '${'api_key_requests'.tr}: ${apiKey.requestCount}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  String _getRoleText(String? role) {
    switch (role) {
      case 'owner':
        return 'role_owner'.tr;
      case 'admin':
        return 'role_admin'.tr;
      case 'user':
        return 'role_user'.tr;
      default:
        return role ?? '-';
    }
  }
}

