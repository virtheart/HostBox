import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        title: const Text('个人信息'),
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
            title: '基本信息',
            children: [
              _buildInfoRow('用户名', user?.name ?? '-'),
              _buildInfoRow('邮箱', user?.email ?? '-'),
              _buildInfoRow('角色', _getRoleText(userModel.role)),
              _buildInfoRow(
                '邮箱验证',
                user?.emailVerified == true ? '已验证' : '未验证',
                valueColor: user?.emailVerified == true ? AppColors.green : AppColors.orange,
              ),
              _buildInfoRow(
                '双因素认证',
                user?.twoFactorEnabled == true ? '已启用' : '未启用',
                valueColor: user?.twoFactorEnabled == true ? AppColors.green : AppColors.red,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 服务器信息
          _buildInfoCard(
            title: '服务器信息',
            children: [
              _buildInfoRow('服务器 IP', user?.serverIp ?? '-'),
              _buildInfoRow('主机', user?.host ?? '-'),
              _buildInfoRow('HTTPS', user?.https == true ? '已启用' : '未启用'),
              _buildInfoRow('证书类型', user?.certificateType ?? '-'),
              if (user?.letsEncryptEmail != null)
                _buildInfoRow('证书邮箱', user!.letsEncryptEmail!),
            ],
          ),
          const SizedBox(height: 16),

          // 权限信息
          _buildInfoCard(
            title: '权限管理',
            children: [
              _buildPermissionRow('创建项目', userModel.canCreateProjects),
              _buildPermissionRow('创建服务', userModel.canCreateServices),
              _buildPermissionRow('删除项目', userModel.canDeleteProjects),
              _buildPermissionRow('删除服务', userModel.canDeleteServices),
              _buildPermissionRow('访问 Docker', userModel.canAccessToDocker),
              _buildPermissionRow('访问 API', userModel.canAccessToAPI),
              _buildPermissionRow('访问 SSH Keys', userModel.canAccessToSSHKeys),
              _buildPermissionRow('访问 Git 提供商', userModel.canAccessToGitProviders),
              _buildPermissionRow('访问 Traefik 文件', userModel.canAccessToTraefikFiles),
              _buildPermissionRow('创建环境', userModel.canCreateEnvironments),
              _buildPermissionRow('删除环境', userModel.canDeleteEnvironments),
            ],
          ),
          const SizedBox(height: 16),

          // API Keys
          if (user?.apiKeys != null && user!.apiKeys!.isNotEmpty)
            _buildInfoCard(
              title: 'API Keys',
              children: user.apiKeys!.map((apiKey) {
                return _buildApiKeyItem(context, apiKey);
              }).toList(),
            ),
          const SizedBox(height: 16),

          // 系统设置
          _buildInfoCard(
            title: '系统设置',
            children: [
              _buildInfoRow(
                'Docker 清理',
                user?.enableDockerCleanup == true ? '已启用' : '未启用',
                valueColor: user?.enableDockerCleanup == true ? AppColors.green : AppColors.textSecondary,
              ),
              if (user?.logCleanupCron != null)
                _buildInfoRow('日志清理计划', user!.logCleanupCron!),
              _buildInfoRow(
                '应用缓存清理',
                user?.cleanupCacheApplications == true ? '已启用' : '未启用',
                valueColor: user?.cleanupCacheApplications == true ? AppColors.green : AppColors.textSecondary,
              ),
              _buildInfoRow(
                '预览环境缓存清理',
                user?.cleanupCacheOnPreviews == true ? '已启用' : '未启用',
                valueColor: user?.cleanupCacheOnPreviews == true ? AppColors.green : AppColors.textSecondary,
              ),
              _buildInfoRow(
                'Compose 缓存清理',
                user?.cleanupCacheOnCompose == true ? '已启用' : '未启用',
                valueColor: user?.cleanupCacheOnCompose == true ? AppColors.green : AppColors.textSecondary,
              ),
              _buildInfoRow(
                '付费功能',
                user?.enablePaidFeatures == true ? '已启用' : '未启用',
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
            AppColors.orange.withValues(alpha: 0.9),
            AppColors.magenta.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.3),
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
                  apiKey.enabled == true ? '启用' : '禁用',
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
                        const SnackBar(content: Text('API Key 已复制到剪贴板')),
                      );
                    }
                  },
                ),
              ],
            ),
          if (apiKey.requestCount != null)
            Text(
              '请求次数: ${apiKey.requestCount}',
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
        return '所有者';
      case 'admin':
        return '管理员';
      case 'user':
        return '用户';
      default:
        return role ?? '-';
    }
  }
}

