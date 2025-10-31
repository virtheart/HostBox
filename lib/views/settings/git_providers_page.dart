import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';

/// Git Providers 设置页面
class GitProvidersPage extends StatelessWidget {
  const GitProvidersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.getBackgroundGradient(context),
        ),
        child: Column(
          children: [
            AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                onPressed: () => Get.back(),
              ),
              title: Text(
                'settings_git'.tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.getTextPrimary(context),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 提示信息
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.geekblue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.geekblue.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: AppColors.geekblue,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'git_providers_description'.tr,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.getTextPrimary(context).withValues(alpha: 0.85),
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Git Providers 列表
                    _buildProviderSection(
                      context: context,
                      icon: Icons.code,
                      title: 'GitHub',
                      description: 'git_provider_github_desc'.tr,
                      color: AppColors.textPrimary,
                      onAdd: () {
                        Get.snackbar(
                          'common_info'.tr,
                          'git_provider_coming_soon'.tr,
                          snackPosition: SnackPosition.TOP,
                          backgroundColor: AppColors.geekblue.withValues(alpha: 0.1),
                          colorText: AppColors.geekblue,
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    _buildProviderSection(
                      context: context,
                      icon: Icons.code_outlined,
                      title: 'GitLab',
                      description: 'git_provider_gitlab_desc'.tr,
                      color: AppColors.volcano,
                      onAdd: () {
                        Get.snackbar(
                          'common_info'.tr,
                          'git_provider_coming_soon'.tr,
                          snackPosition: SnackPosition.TOP,
                          backgroundColor: AppColors.geekblue.withValues(alpha: 0.1),
                          colorText: AppColors.geekblue,
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    _buildProviderSection(
                      context: context,
                      icon: Icons.cloud_outlined,
                      title: 'Bitbucket',
                      description: 'git_provider_bitbucket_desc'.tr,
                      color: AppColors.geekblue,
                      onAdd: () {
                        Get.snackbar(
                          'common_info'.tr,
                          'git_provider_coming_soon'.tr,
                          snackPosition: SnackPosition.TOP,
                          backgroundColor: AppColors.geekblue.withValues(alpha: 0.1),
                          colorText: AppColors.geekblue,
                        );
                      },
                    ),
            const SizedBox(height: 16),
            
            _buildProviderSection(
              context: context,
              icon: Icons.cloud_circle_outlined,
              title: 'Gitea',
              description: 'git_provider_gitea_desc'.tr,
              color: AppColors.green,
              onAdd: () {
                Get.snackbar(
                  'common_info'.tr,
                  'git_provider_coming_soon'.tr,
                  snackPosition: SnackPosition.TOP,
                  backgroundColor: AppColors.geekblue.withValues(alpha: 0.1),
                  colorText: AppColors.geekblue,
                );
              },
            ),
          ],
        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建 Provider 配置区域
  Widget _buildProviderSection({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onAdd,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onAdd,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.getTextPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.getTextSecondary(context).withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppColors.getTextSecondary(context).withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

