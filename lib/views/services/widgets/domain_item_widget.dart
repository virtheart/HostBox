import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../widgets/common/dns_config_dialog.dart';
import '../service_detail_controller.dart';

class DomainItemWidget extends StatelessWidget {
  final Map<String, dynamic> domain;
  final ServiceDetailController controller;

  const DomainItemWidget({
    super.key,
    required this.domain,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final domainId = domain['domainId'] ?? domain['id'] ?? '';
    final host = domain['host'] ?? 'N/A';
    final path = domain['path'] ?? '/';
    final port = domain['port']?.toString() ?? 'N/A';
    final https = domain['https'] ?? false;
    final certificateType = domain['certificateType'] ?? 'letsencrypt';

    return Obx(() {
      final validationState = controller.domainValidationStates[domainId] ?? {
        'isValidating': false,
        'isValid': null,
        'error': null,
      };
      final isValidating = validationState['isValidating'] as bool? ?? false;
      final isValid = validationState['isValid'] as bool?;

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.textSecondary.withValues(alpha: 0.1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 第一行：域名和帮助按钮
            Row(
              children: [
                // HTTPS 图标
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: https 
                        ? AppColors.green.withValues(alpha: 0.1)
                        : AppColors.textSecondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    https ? Icons.lock : Icons.lock_open,
                    size: 16,
                    color: https ? AppColors.green : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                
                // 域名
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        host,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        https ? 'HTTPS' : 'HTTP',
                        style: TextStyle(
                          fontSize: 11,
                          color: https 
                              ? AppColors.green 
                              : AppColors.textSecondary.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // 帮助按钮
                IconButton(
                  icon: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppColors.geekblue.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.help_outline,
                      size: 16,
                      color: AppColors.geekblue,
                    ),
                  ),
                  onPressed: () {
                    DnsConfigDialog.show(
                      context,
                      host,
                      controller.serverIp.value,
                    );
                  },
                  tooltip: 'dns_config_guide_title'.tr,
                ),
                
                // 验证按钮
                _buildValidationButton(
                  domainId: domainId,
                  domainHost: host,
                  isValidating: isValidating,
                  isValid: isValid,
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            
            // 第二行：详细信息
            Row(
              children: [
                _buildInfoChip(
                  icon: Icons.route,
                  label: 'Path',
                  value: path,
                ),
                const SizedBox(width: 16),
                _buildInfoChip(
                  icon: Icons.settings_ethernet,
                  label: 'domains_port'.tr,
                  value: port,
                ),
                const SizedBox(width: 16),
                _buildInfoChip(
                  icon: Icons.verified_user_outlined,
                  label: 'Cert',
                  value: certificateType,
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.textSecondary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 14,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary.withValues(alpha: 0.6),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildValidationButton({
    required String domainId,
    required String domainHost,
    required bool isValidating,
    required bool? isValid,
  }) {
    Color buttonColor;
    IconData buttonIcon;
    String buttonText;

    if (isValidating) {
      buttonColor = AppColors.gold;
      buttonIcon = Icons.refresh;
      buttonText = 'domains_validating'.tr;
    } else if (isValid == true) {
      buttonColor = AppColors.green;
      buttonIcon = Icons.check_circle;
      buttonText = 'domains_valid'.tr;
    } else {
      buttonColor = AppColors.gold;
      buttonIcon = Icons.sync;
      buttonText = 'domains_validate'.tr;
    }

    return GestureDetector(
      onTap: isValidating
          ? null
          : () => controller.validateDomainDNS(domainId, domainHost),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: buttonColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: buttonColor.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isValidating)
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(buttonColor),
                ),
              )
            else
              Icon(
                buttonIcon,
                size: 14,
                color: buttonColor,
              ),
            const SizedBox(width: 6),
            Text(
              buttonText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: buttonColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

