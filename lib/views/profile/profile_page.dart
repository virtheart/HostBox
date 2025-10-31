import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import 'profile_controller.dart';
import 'widgets/profile_header.dart';
import 'widgets/user_card.dart';
import 'widgets/settings_grid_item.dart';
import 'widgets/server_config_card.dart';
import '../user_detail/user_detail_page.dart';
import '../language_settings/language_settings_page.dart';

/// 个人中心页面
class ProfilePage extends GetView<ProfileController> {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    // 确保控制器只初始化一次
    if (!Get.isRegistered<ProfileController>()) {
      Get.put(ProfileController());
    }
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: Obx(() => controller.isLoading.value
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: controller.loadUserData,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      // 页面标题
                      _buildAnimated(const ProfileHeader(), 0),
                      const SizedBox(height: 24),
                      // 用户信息卡片
                      Obx(() => _buildAnimated(
                        UserCard(
                          name: controller.userModel.value?.user?.name ?? 'profile_username'.tr,
                          email: controller.userModel.value?.user?.email ?? '',
                          onTap: () {
                            if (controller.userModel.value != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => UserDetailPage(
                                    userModel: controller.userModel.value!,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        0.2,
                      )),
                      const SizedBox(height: 20),
                      // 服务器配置卡片
                      Obx(() => _buildAnimated(
                        ServerConfigCard(
                          userDetail: controller.userModel.value?.user,
                        ),
                        0.3,
                      )),
                      const SizedBox(height: 24),
                      // 设置选项
                      _buildAnimatedSettingsSection(),
                      const SizedBox(height: 100), // 底部导航栏空间
                    ],
                  ),
                )),
        ),
      ),
    );
  }

  /// 通用动画包装器
  Widget _buildAnimated(Widget child, double delay) {
    return FadeTransition(
      opacity: controller.animationController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: controller.animationController,
          curve: Interval(delay, 1.0, curve: Curves.easeOut),
        )),
        child: child,
      ),
    );
  }

  /// 构建设置网格
  Widget _buildAnimatedSettingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text(
            'profile_settings_management'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildAnimated(
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.95,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: controller.settingsItems.length,
            itemBuilder: (context, index) {
              final item = controller.settingsItems[index];
              return SettingsGridItem(
                icon: item.icon,
                title: item.title,
                color: item.color,
                onTap: () => _handleSettingItemTap(context, item.title),
              );
            },
          ),
          0.4,
        ),
      ],
    );
  }

  /// 处理设置项点击
  void _handleSettingItemTap(BuildContext context, String title) {
    if (title == 'settings_language'.tr) {
      Get.to(() => const LanguageSettingsPage());
    } else {
      controller.handleSettingItemTap(context, title);
    }
  }
}
