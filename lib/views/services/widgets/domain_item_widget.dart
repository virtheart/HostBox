import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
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
            // 第一行：锁图标 + 域名 + 帮助按钮
            Row(
              children: [
                // HTTPS/HTTP 锁图标
                Icon(
                  https ? Icons.lock : Icons.lock_open,
                  size: 18,
                  color: https ? AppColors.green : AppColors.gold,
                ),
                const SizedBox(width: 10),
                
                // 域名（可点击）
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      _openDomain(host, https);
                    },
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            host,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                              decoration: TextDecoration.underline,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.open_in_new,
                          size: 14,
                          color: AppColors.primary.withValues(alpha: 0.6),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // 帮助按钮
                IconButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    showDialog(
                      context: context,
                      builder: (context) => DnsConfigDialog(
                        domain: host,
                        serverIp: controller.serverIp.value,
                      ),
                    );
                  },
                  icon: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppColors.geekblue.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.help_outline,
                      size: 16,
                      color: AppColors.geekblue,
                    ),
                  ),
                  tooltip: 'dns_config_guide_title'.tr,
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // 第二行：Path 和 Port
            Row(
              children: [
                Expanded(
                  child: _buildInfoChip(
                    icon: Icons.route,
                    label: 'Path',
                    value: path,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildInfoChip(
                    icon: Icons.settings_ethernet,
                    label: 'domains_port'.tr,
                    value: port,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 8),
            
            // 第三行：Cert 和 Validate DNS 按钮
            Row(
              children: [
                Expanded(
                  child: _buildInfoChip(
                    icon: Icons.verified_user_outlined,
                    label: 'Cert',
                    value: certificateType,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildValidationButton(
                    domainId: domainId,
                    domainHost: host,
                    isValidating: isValidating,
                    isValid: isValid,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  /// 打开域名
  Future<void> _openDomain(String host, bool https) async {
    final protocol = https ? 'https' : 'http';
    final url = Uri.parse('$protocol://$host');
    
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar(
          'common_error'.tr,
          'Unable to open $host',
          snackPosition: SnackPosition.TOP,
          backgroundColor: AppColors.red,
          colorText: Colors.white,
        );
      }
    } catch (_) {
      Get.snackbar(
        'common_error'.tr,
        'Unable to open $host',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red,
        colorText: Colors.white,
      );
    }
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      height: 52,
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
              mainAxisAlignment: MainAxisAlignment.center,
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
          : () {
              HapticFeedback.lightImpact();
              controller.validateDomainDNS(domainId, domainHost);
            },
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: buttonColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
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
            Flexible(
              child: Text(
                buttonText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: buttonColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

