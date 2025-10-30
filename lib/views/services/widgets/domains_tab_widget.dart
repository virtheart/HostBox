import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../service_detail_controller.dart';
import 'domain_item_widget.dart';

/// Domains Tab 组件
class DomainsTabWidget extends GetView<ServiceDetailController> {
  const DomainsTabWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tabData = controller.tabDataCache[controller.currentTabIndex.value];
      final domains = (tabData?['domains'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      
      if (domains.isEmpty) {
        return _buildEmptyState();
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 域名数量统计
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '${domains.length} ${'domains_count'.tr}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary.withValues(alpha: 0.7),
                ),
              ),
            ),

            // 域名列表
            ...domains.map((domain) => DomainItemWidget(
              domain: domain,
              controller: controller,
            )),
          ],
        ),
      );
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.language,
                size: 48,
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'domains_empty_title'.tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'domains_empty_desc'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary.withValues(alpha: 0.7),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

