import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_colors.dart';
import '../../widgets/common/settings_page_header.dart';

/// 帮助中心页面
class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBackground(context),
      body: Column(
        children: [
          SettingsPageHeader(title: 'settings_help'.tr),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.getBackgroundGradient(context),
              ),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 快速链接部分
                  _buildSectionTitle(context, 'help_quick_links'.tr),
                  const SizedBox(height: 12),
                  _buildQuickLinkCard(
                    context,
                    icon: Icons.menu_book,
                    title: 'help_documentation'.tr,
                    description: 'help_documentation_desc'.tr,
                    onTap: () => _launchURL('https://docs.dokploy.com'),
                  ),
                  const SizedBox(height: 12),
                  _buildQuickLinkCard(
                    context,
                    icon: Icons.computer,
                    title: 'help_api_reference'.tr,
                    description: 'help_api_reference_desc'.tr,
                    onTap: () => _launchURL('https://docs.dokploy.com/api'),
                  ),
                  const SizedBox(height: 12),
                  _buildQuickLinkCard(
                    context,
                    icon: Icons.support_agent,
                    title: 'help_community'.tr,
                    description: 'help_community_desc'.tr,
                    onTap: () => _launchURL('https://discord.gg/2tBnJ3jDJc'),
                  ),
                  const SizedBox(height: 12),
                  _buildQuickLinkCard(
                    context,
                    icon: Icons.bug_report,
                    title: 'help_report_issue'.tr,
                    description: 'help_report_issue_desc'.tr,
                    onTap: () => _launchURL('https://github.com/Dokploy/dokploy/issues'),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // 常见问题部分
                  _buildSectionTitle(context, 'help_faq'.tr),
                  const SizedBox(height: 12),
                  _buildFAQItem(
                    context,
                    question: 'help_faq_1_q'.tr,
                    answer: 'help_faq_1_a'.tr,
                  ),
                  const SizedBox(height: 12),
                  _buildFAQItem(
                    context,
                    question: 'help_faq_2_q'.tr,
                    answer: 'help_faq_2_a'.tr,
                  ),
                  const SizedBox(height: 12),
                  _buildFAQItem(
                    context,
                    question: 'help_faq_3_q'.tr,
                    answer: 'help_faq_3_a'.tr,
                  ),
                  const SizedBox(height: 12),
                  _buildFAQItem(
                    context,
                    question: 'help_faq_4_q'.tr,
                    answer: 'help_faq_4_a'.tr,
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // 联系方式部分
                  _buildSectionTitle(context, 'help_contact'.tr),
                  const SizedBox(height: 12),
                  _buildContactCard(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建章节标题
  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.getTextPrimary(context),
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  /// 构建快速链接卡片
  Widget _buildQuickLinkCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.getBorder(context),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 24,
                    color: Colors.white,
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
                          color: AppColors.getTextSecondary(context).withValues(alpha: 0.8),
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

  /// 构建常见问题项
  Widget _buildFAQItem(
    BuildContext context, {
    required String question,
    required String answer,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.getBorder(context),
        ),
      ),
      child: Theme(
        data: ThemeData(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          title: Text(
            question,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.getTextPrimary(context),
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                answer,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.getTextSecondary(context).withValues(alpha: 0.9),
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建联系卡片
  Widget _buildContactCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.9),
            AppColors.geekblue.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.email,
            size: 48,
            color: Colors.white,
          ),
          const SizedBox(height: 16),
          Text(
            'help_contact_desc'.tr,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => _launchURL('mailto:support@dokploy.com'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text('help_email_us'.tr),
          ),
        ],
      ),
    );
  }

  /// 打开 URL
  Future<void> _launchURL(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar(
          'common_error'.tr,
          'help_cannot_open_url'.tr,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'help_cannot_open_url'.tr,
        snackPosition: SnackPosition.TOP,
      );
    }
  }
}

