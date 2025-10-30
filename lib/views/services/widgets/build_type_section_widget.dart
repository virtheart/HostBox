import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../service_detail_controller.dart';

/// Build Type 配置部分组件
class BuildTypeSectionWidget extends GetView<ServiceDetailController> {
  const BuildTypeSectionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.1),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题和保存按钮
          _buildHeader(),
          const SizedBox(height: 16),
          
          // 信息提示框
          _buildInfoBox(),
          const SizedBox(height: 20),
          
          // Build Type 选项
          _buildBuildTypeOptions(),
          const SizedBox(height: 20),
          
          // 根据 Build Type 显示不同的配置字段
          Obx(() => _buildBuildTypeSpecificFields()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'service_build_type_title'.tr,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'service_build_type_subtitle'.tr,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        ElevatedButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            controller.saveBuildTypeConfig();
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

  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.geekblue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.geekblue.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 20,
            color: AppColors.geekblue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'service_build_type_info'.tr,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.geekblue,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuildTypeOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'service_build_type_label'.tr,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Obx(() => Column(
          children: [
            _buildBuildTypeOption('dockerfile', 'service_build_type_dockerfile'.tr),
            const SizedBox(height: 8),
            _buildBuildTypeOption('railpack', 'service_build_type_railpack'.tr, isNew: true),
            const SizedBox(height: 8),
            _buildBuildTypeOption('nixpacks', 'service_build_type_nixpacks'.tr),
            const SizedBox(height: 8),
            _buildBuildTypeOption('heroku_buildpacks', 'service_build_type_heroku'.tr),
            const SizedBox(height: 8),
            _buildBuildTypeOption('paketo_buildpacks', 'service_build_type_paketo'.tr),
            const SizedBox(height: 8),
            _buildBuildTypeOption('static', 'service_build_type_static'.tr),
          ],
        )),
      ],
    );
  }

  Widget _buildBuildTypeOption(String value, String label, {bool isNew = false}) {
    final isSelected = controller.selectedBuildType.value == value;
    
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        controller.selectedBuildType.value = value;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : AppColors.textSecondary.withValues(alpha: 0.1),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.3),
                  width: 2,
                ),
                color: isSelected ? AppColors.primary : Colors.transparent,
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(
                        Icons.check,
                        size: 12,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
            if (isNew) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'service_new_label'.tr,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.green,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBuildTypeSpecificFields() {
    switch (controller.selectedBuildType.value) {
      case 'dockerfile':
        return _buildDockerfileFields();
      case 'railpack':
        return _buildRailpackFields();
      case 'nixpacks':
        return _buildNixpacksFields();
      case 'heroku_buildpacks':
        return _buildHerokuBuildpacksFields();
      case 'paketo_buildpacks':
        return const SizedBox.shrink(); // No extra fields
      case 'static':
        return _buildStaticFields();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildDockerfileFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
          label: 'service_dockerfile'.tr,
          controller: controller.dockerFileController,
          hintText: 'service_dockerfile_hint'.tr,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'service_docker_context_path'.tr,
          controller: controller.dockerContextPathController,
          hintText: 'service_docker_context_path_hint'.tr,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'service_docker_build_stage'.tr,
          controller: controller.dockerBuildStageController,
          hintText: 'service_docker_build_stage_hint'.tr,
          description: 'service_docker_build_stage_desc'.tr,
        ),
      ],
    );
  }

  Widget _buildRailpackFields() {
    return _buildTextField(
      label: 'service_railpack_version'.tr,
      controller: controller.railpackVersionController,
      hintText: 'service_railpack_version_hint'.tr,
    );
  }

  Widget _buildNixpacksFields() {
    return _buildTextField(
      label: 'service_publish_directory'.tr,
      controller: controller.publishDirectoryController,
      hintText: 'service_publish_directory_hint'.tr,
      description: 'service_publish_directory_desc'.tr,
    );
  }

  Widget _buildHerokuBuildpacksFields() {
    return _buildTextField(
      label: 'service_heroku_version'.tr,
      controller: controller.herokuVersionController,
      hintText: 'service_heroku_version_hint'.tr,
      optional: true,
    );
  }

  Widget _buildStaticFields() {
    return Obx(() => Row(
      children: [
        Checkbox(
          value: controller.isSinglePageApplication.value,
          onChanged: (value) {
            controller.isSinglePageApplication.value = value ?? false;
          },
          activeColor: AppColors.green,
        ),
        const SizedBox(width: 8),
        Text(
          'service_static_spa'.tr,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    ));
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    String? description,
    bool optional = false,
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
        if (description != null) ...[
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
              height: 1.5,
            ),
          ),
        ],
        const SizedBox(height: 8),
        TextField(
          controller: controller,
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

