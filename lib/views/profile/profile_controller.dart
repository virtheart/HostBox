import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';
import '../../config/app_colors.dart';

/// Profile 页面控制器
/// 管理用户信息和设置
class ProfileController extends GetxController with GetSingleTickerProviderStateMixin {
  final _userService = UserService();

  // 响应式状态
  final Rx<UserModel?> userModel = Rx<UserModel?>(null);
  final isLoading = true.obs;

  // 动画控制器
  late AnimationController animationController;

  // 设置项数据
  late final List<SettingsGridItemData> settingsItems;

  @override
  void onInit() {
    super.onInit();
    
    // 初始化动画控制器
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    
    // 初始化设置项
    _initSettingsItems();
    
    // 启动动画
    animationController.forward();
  }

  @override
  void onReady() {
    super.onReady();
    // 页面渲染完成后才加载数据
    loadUserData();
  }

  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }

  /// 初始化设置项
  void _initSettingsItems() {
    settingsItems = [
      SettingsGridItemData(
        icon: Icons.dns_rounded,
        title: 'settings_web_server'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.person_rounded,
        title: 'settings_profile'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.storage_rounded,
        title: 'settings_remote_servers'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.people_rounded,
        title: 'settings_users'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.key_rounded,
        title: 'settings_ssh_keys'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.smart_toy_rounded,
        title: 'settings_ai'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.code_rounded,
        title: 'settings_git'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.inventory_2_rounded,
        title: 'settings_registry'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.cloud_upload_rounded,
        title: 'settings_s3'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.verified_user_rounded,
        title: 'settings_certificates'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.hub_rounded,
        title: 'settings_cluster'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.notifications_rounded,
        title: 'settings_notifications'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.palette_rounded,
        title: 'settings_theme'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.language_rounded,
        title: 'settings_language'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.help_outline_rounded,
        title: 'settings_help'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.info_outline_rounded,
        title: 'settings_about'.tr,
        color: AppColors.primary,
      ),
      SettingsGridItemData(
        icon: Icons.logout_rounded,
        title: 'settings_logout'.tr,
        color: AppColors.red,
      ),
    ];
  }

  /// 加载用户数据
  Future<void> loadUserData() async {
    try {
      isLoading.value = true;
      final user = await _userService.getCurrentUser();
      userModel.value = user;
    } catch (e) {
    } finally {
      isLoading.value = false;
    }
  }

  /// 显示退出登录对话框
  void showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('logout_title'.tr),
        content: Text('logout_confirm'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('cancel'.tr),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _handleLogout(context);
            },
            child: Text('confirm'.tr),
          ),
        ],
      ),
    );
  }

  /// 处理退出登录
  void _handleLogout(BuildContext context) {
    // TODO: 实现退出登录逻辑
    Get.snackbar(
      'success'.tr,
      'logout_success'.tr,
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 2),
    );
  }

  /// 处理设置项点击
  void handleSettingItemTap(BuildContext context, String title) {
    if (title == 'settings_language'.tr) {
      // 导航到语言设置页面（在 View 中处理）
    } else if (title == 'settings_git'.tr) {
      Get.toNamed('/git-providers');
    } else if (title == 'settings_ssh_keys'.tr) {
      Get.toNamed('/ssh-keys');
    } else if (title == 'settings_cluster'.tr) {
      Get.toNamed('/cluster-manage');
    } else if (title == 'settings_theme'.tr) {
      Get.toNamed('/theme-settings');
    } else if (title == 'settings_help'.tr) {
      Get.toNamed('/help-center');
    } else if (title == 'settings_about'.tr) {
      Get.toNamed('/about');
    } else if (title == 'settings_certificates'.tr) {
      Get.toNamed('/certificates');
    } else if (title == 'settings_registry'.tr) {
      Get.toNamed('/registry');
    } else if (title == 'settings_logout'.tr) {
      showLogoutDialog(context);
    } else {
      // 未实现的功能，暂不提示
    }
  }
}

/// 设置项数据模型
class SettingsGridItemData {
  final IconData icon;
  final String title;
  final Color color;

  const SettingsGridItemData({
    required this.icon,
    required this.title,
    required this.color,
  });
}

