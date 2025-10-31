import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../service_detail_controller.dart';

/// Provider 配置部分组件
class ProviderSectionWidget extends GetView<ServiceDetailController> {
  const ProviderSectionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.getBorder(context),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题和保存按钮
          _buildHeader(context),
          const SizedBox(height: 20),
          
          // Provider 选项
          _buildProviderOptions(),
          const SizedBox(height: 20),
          
          // 根据选择的 Provider 显示不同的字段
          _buildProviderFields(),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'service_provider_title'.tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.getTextPrimary(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'service_provider_subtitle'.tr,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.getTextSecondary(context).withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        ElevatedButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            controller.saveProviderConfig();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            elevation: 0,
          ),
          child: Text(
            'service_save'.tr,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProviderOptions() {
    final providers = [
      {'value': 'github', 'label': 'service_provider_github'.tr, 'icon': Icons.code},
      {'value': 'gitlab', 'label': 'service_provider_gitlab'.tr, 'icon': Icons.code_outlined},
      {'value': 'bitbucket', 'label': 'service_provider_bitbucket'.tr, 'icon': Icons.cloud_outlined},
      {'value': 'gitea', 'label': 'service_provider_gitea'.tr, 'icon': Icons.cloud_circle_outlined},
      {'value': 'docker', 'label': 'service_provider_docker'.tr, 'icon': Icons.widgets},
      {'value': 'git', 'label': 'service_provider_git'.tr, 'icon': Icons.storage},
      {'value': 'drop', 'label': 'service_provider_drop'.tr, 'icon': Icons.file_upload},
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: providers.asMap().entries.map((entry) {
            final index = entry.key;
            final provider = entry.value;
            return Padding(
              padding: EdgeInsets.only(right: index < providers.length - 1 ? 4 : 0),
              child: _buildProviderOption(
                provider['value'] as String,
                provider['label'] as String,
                provider['icon'] as IconData,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildProviderOption(String value, String label, IconData icon) {
    return Obx(() {
      final isSelected = controller.selectedProvider.value == value;
      
      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          controller.selectedProvider.value = value;
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildProviderFields() {
    return Obx(() {
      switch (controller.selectedProvider.value) {
        case 'docker':
          return _buildDockerFields();
        case 'drop':
          return _buildDropFields();
        case 'git':
          return _buildGitFields();
        case 'github':
        case 'gitlab':
        case 'bitbucket':
        case 'gitea':
          return _buildGitProviderFields();
        default:
          return const SizedBox.shrink();
      }
    });
  }

  Widget _buildDockerFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
          label: 'service_docker_image'.tr,
          controller: controller.dockerImageController,
          hintText: 'service_docker_image_hint'.tr,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'service_registry_url'.tr,
          controller: controller.registryUrlController,
          hintText: 'service_registry_url_hint'.tr,
          optional: true,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'service_username'.tr,
          controller: controller.usernameController,
          hintText: 'service_username_hint'.tr,
          optional: true,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'service_password'.tr,
          controller: controller.passwordController,
          hintText: 'service_password_hint'.tr,
          obscureText: true,
          optional: true,
        ),
      ],
    );
  }

  Widget _buildDropFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
          label: 'service_drop_build_path'.tr,
          controller: controller.buildPathController,
          hintText: 'service_drop_build_path_hint'.tr,
        ),
        const SizedBox(height: 16),
        
        // Zip File 上传区域
        Text(
          'service_drop_zip_file'.tr,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            Get.snackbar(
              'common_info'.tr,
              'service_upload_coming_soon'.tr,
              snackPosition: SnackPosition.TOP,
            );
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.textSecondary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.textSecondary.withValues(alpha: 0.2),
                width: 2,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 48,
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  'service_drop_upload_hint'.tr,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'service_drop_upload_formats'.tr,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGitFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Repository URL with SSH Key button
        Row(
          children: [
            Expanded(
              child: Text(
                'service_git_repository_url'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                Get.toNamed('/ssh-keys');
              },
              icon: const Icon(Icons.key, size: 14),
              label: Text(
                'service_git_add_ssh_key'.tr,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                side: BorderSide(color: AppColors.geekblue.withValues(alpha: 0.3)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller.repositoryUrlController,
          decoration: InputDecoration(
            hintText: 'service_git_repository_url_hint'.tr,
            hintStyle: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
        const SizedBox(height: 16),
        
        _buildTextField(
          label: 'service_git_branch'.tr,
          controller: controller.branchController,
          hintText: 'service_git_branch_hint'.tr,
        ),
        const SizedBox(height: 16),
        
        _buildTextField(
          label: 'service_git_build_path'.tr,
          controller: controller.buildPathController,
          hintText: 'service_git_build_path_hint'.tr,
        ),
        const SizedBox(height: 16),
        
        _buildTextField(
          label: 'service_git_watch_paths'.tr,
          controller: controller.watchPathsController,
          hintText: 'service_git_watch_paths_hint'.tr,
          optional: true,
        ),
        const SizedBox(height: 16),
        
        // Enable Submodules
        Obx(() => Row(
          children: [
            Switch(
              value: controller.enableSubmodules.value,
              onChanged: (value) {
                controller.enableSubmodules.value = value;
              },
              activeTrackColor: AppColors.green,
            ),
            const SizedBox(width: 12),
            Text(
              'service_git_enable_submodules'.tr,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        )),
      ],
    );
  }

  Widget _buildGitProviderFields() {
    final provider = controller.selectedProvider.value;
    List<Map<String, dynamic>> providers = [];
    String providerName = '';
    
    switch (provider) {
      case 'github':
        providers = controller.githubProviders.value;
        providerName = 'GitHub';
        break;
      case 'gitlab':
        providers = controller.gitlabProviders.value;
        providerName = 'GitLab';
        break;
      case 'bitbucket':
        providers = controller.bitbucketProviders.value;
        providerName = 'Bitbucket';
        break;
      case 'gitea':
        providers = controller.giteaProviders.value;
        providerName = 'Gitea';
        break;
    }
    
    if (providers.isEmpty) {
      return _buildGitProviderEmptyState(providerName);
    }
    
    // TODO: 显示 Git Provider 列表和选择
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Found ${providers.length} $providerName provider(s)',
        style: const TextStyle(
          fontSize: 13,
          color: AppColors.green,
        ),
      ),
    );
  }

  Widget _buildGitProviderEmptyState(String providerName) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 20,
                color: AppColors.gold,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'service_git_provider_empty_message'.tr.replaceAll('GitHub', providerName),
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.gold,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              HapticFeedback.lightImpact();
              Get.toNamed('/git-providers');
            },
            icon: const Icon(Icons.settings, size: 16),
            label: Text('service_git_provider_settings_button'.tr),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.gold,
              side: BorderSide(color: AppColors.gold),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    bool optional = false,
    bool obscureText = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            if (optional) ...[
              const SizedBox(width: 6),
              Text(
                '(Optional)',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary.withValues(alpha: 0.6),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }
}

