import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_colors.dart';
import '../../widgets/common/settings_page_header.dart';
import 'about_controller.dart';

/// 关于页面
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(AboutController());

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.getBackgroundGradient(context),
        ),
        child: Column(
          children: [
            SettingsPageHeader(title: 'settings_about'.tr),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Logo 和版本信息
                    _buildLogoSection(context, controller),
                    const SizedBox(height: 32),

                    // 版本信息卡片
                    _buildVersionCard(context, controller),
                    const SizedBox(height: 16),

                    // 项目信息
                    _buildProjectInfoCard(context),
                    const SizedBox(height: 16),

                    // 链接
                    _buildLinksCard(context),
                    const SizedBox(height: 16),

                    // 许可证
                    _buildLicenseCard(context),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建 Logo 部分
  Widget _buildLogoSection(BuildContext context, AboutController controller) {
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.rocket_launch,
            size: 50,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'HostBox',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: AppColors.getTextPrimary(context),
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Obx(() => Text(
          'about_version'.trParams({
            'version': controller.version.value.isEmpty 
                ? 'Loading...' 
                : controller.version.value,
          }),
          style: TextStyle(
            fontSize: 16,
            color: AppColors.getTextSecondary(context).withValues(alpha: 0.8),
          ),
        )),
      ],
    );
  }

  /// 构建版本信息卡片
  Widget _buildVersionCard(BuildContext context, AboutController controller) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.getBorder(context),
        ),
      ),
      child: Column(
        children: [
          _buildInfoRow(
            icon: Icons.label,
            title: 'about_current_version'.tr,
            value: controller.version.value.isEmpty 
                ? 'Loading...' 
                : controller.version.value,
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),
          Obx(() {
            if (controller.latestVersion.value.isEmpty) {
              return _buildInfoRow(
                icon: Icons.cloud_download,
                title: 'about_latest_version'.tr,
                value: 'Checking...',
              );
            }
            
            final isUpToDate = controller.version.value == controller.latestVersion.value;
            
            return Column(
              children: [
                _buildInfoRow(
                  icon: Icons.cloud_download,
                  title: 'about_latest_version'.tr,
                  value: controller.latestVersion.value,
                  trailing: isUpToDate
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'about_up_to_date'.tr,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.green,
                            ),
                          ),
                        )
                      : ElevatedButton(
                          onPressed: () => controller.checkForUpdates(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                          ),
                          child: Text('about_update'.tr),
                        ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// 构建项目信息卡片
  Widget _buildProjectInfoCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.getBorder(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'about_project_info'.tr,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.getTextPrimary(context),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'about_project_desc'.tr,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.getTextSecondary(context).withValues(alpha: 0.9),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建链接卡片
  Widget _buildLinksCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.getBorder(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'about_links'.tr,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.getTextPrimary(context),
            ),
          ),
          const SizedBox(height: 16),
          _buildLinkItem(
            icon: Icons.language,
            title: 'about_website'.tr,
            url: 'https://dokploy.com',
          ),
          const SizedBox(height: 12),
          _buildLinkItem(
            icon: Icons.code,
            title: 'about_github'.tr,
            url: 'https://github.com/Dokploy/dokploy',
          ),
          const SizedBox(height: 12),
          _buildLinkItem(
            icon: Icons.forum,
            title: 'about_discord'.tr,
            url: 'https://discord.gg/2tBnJ3jDJc',
          ),
          const SizedBox(height: 12),
          _buildLinkItem(
            icon: Icons.menu_book,
            title: 'about_documentation'.tr,
            url: 'https://docs.dokploy.com',
          ),
        ],
      ),
    );
  }

  /// 构建许可证卡片
  Widget _buildLicenseCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.getBorder(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'about_license'.tr,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.getTextPrimary(context),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'about_license_desc'.tr,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.getTextSecondary(context).withValues(alpha: 0.9),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () => _launchURL('https://github.com/Dokploy/dokploy/blob/main/LICENSE'),
            icon: const Icon(Icons.description, size: 18),
            label: Text('about_view_license'.tr),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: AppColors.primary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Builder(
                builder: (context) => Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.getTextSecondary(context).withValues(alpha: 0.8),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Builder(
                builder: (context) => Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  /// 构建链接项
  Widget _buildLinkItem({
    required IconData icon,
    required String title,
    required String url,
  }) {
    return InkWell(
      onTap: () => _launchURL(url),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Builder(
                builder: (context) => Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ),
            ),
            Builder(
              builder: (context) => Icon(
                Icons.open_in_new,
                size: 16,
                color: AppColors.getTextSecondary(context).withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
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
          'about_cannot_open_url'.tr,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'about_cannot_open_url'.tr,
        snackPosition: SnackPosition.TOP,
      );
    }
  }
}

