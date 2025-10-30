import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../service_detail_controller.dart';

/// 数据库凭证组件
class DatabaseCredentialsWidget extends GetView<ServiceDetailController> {
  const DatabaseCredentialsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInternalCredentialsSection(),
          const SizedBox(height: 20),
          _buildExternalCredentialsSection(),
        ],
      ),
    );
  }

  Widget _buildInternalCredentialsSection() {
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
          Text(
            'service_internal_credentials'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          
          Obx(() {
            final data = controller.serviceData.value ?? {};
            return Column(
              children: [
                _buildCredentialField(
                  label: 'service_db_user'.tr,
                  value: data['internalUser']?.toString() ?? 'N/A',
                  canCopy: true,
                ),
                const SizedBox(height: 16),
                _buildCredentialField(
                  label: 'service_db_password'.tr,
                  value: data['internalPassword']?.toString() ?? 'N/A',
                  isPassword: true,
                  isVisible: controller.isInternalPasswordVisible.value,
                  onToggleVisibility: () {
                    controller.isInternalPasswordVisible.value = !controller.isInternalPasswordVisible.value;
                  },
                  canCopy: true,
                ),
                const SizedBox(height: 16),
                _buildCredentialField(
                  label: 'service_db_database'.tr,
                  value: data['databaseName']?.toString() ?? 'N/A',
                  canCopy: true,
                ),
                const SizedBox(height: 16),
                _buildCredentialField(
                  label: 'service_db_connection_url'.tr,
                  value: data['internalConnectionUrl']?.toString() ?? 'N/A',
                  isPassword: true,
                  isVisible: controller.isInternalConnectionUrlVisible.value,
                  onToggleVisibility: () {
                    controller.isInternalConnectionUrlVisible.value = !controller.isInternalConnectionUrlVisible.value;
                  },
                  canCopy: true,
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildExternalCredentialsSection() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'service_external_credentials'.tr,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  // TODO: 实现保存外部端口功能
                  Get.snackbar(
                    'common_info'.tr,
                    'service_save_success'.tr,
                    snackPosition: SnackPosition.TOP,
                  );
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
          ),
          const SizedBox(height: 16),
          
          Text(
            'service_external_port'.tr,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'service_external_port_hint'.tr,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller.externalPortController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'service_external_port_placeholder'.tr,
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
      ),
    );
  }

  Widget _buildCredentialField({
    required String label,
    required String value,
    bool isPassword = false,
    bool isVisible = false,
    VoidCallback? onToggleVisibility,
    bool canCopy = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.textSecondary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.textSecondary.withValues(alpha: 0.1),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  isPassword && !isVisible ? '••••••••••••••••' : value,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary.withValues(alpha: 0.9),
                    fontFamily: isPassword ? null : 'monospace',
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isPassword && onToggleVisibility != null) ...[
                const SizedBox(width: 12),
                IconButton(
                  icon: Icon(
                    isVisible ? Icons.visibility_off : Icons.visibility,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    onToggleVisibility();
                  },
                  tooltip: isVisible ? 'service_hide'.tr : 'service_show'.tr,
                ),
              ],
              if (canCopy) ...[
                const SizedBox(width: 12),
                IconButton(
                  icon: Icon(
                    Icons.copy,
                    size: 18,
                    color: AppColors.geekblue,
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Clipboard.setData(ClipboardData(text: value));
                    Get.snackbar(
                      'common_success'.tr,
                      'service_copy_success'.tr,
                      snackPosition: SnackPosition.TOP,
                      duration: const Duration(seconds: 2),
                    );
                  },
                  tooltip: 'service_copy'.tr,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

