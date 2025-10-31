import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 主题控制器 - 管理主题切换
class ThemeController extends GetxController {
  // 当前主题模式
  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;
  
  // SharedPreferences 键
  static const String _themeModeKey = 'theme_mode';

  @override
  void onInit() {
    super.onInit();
    _loadThemeMode();
  }

  /// 从本地存储加载主题设置
  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeModeString = prefs.getString(_themeModeKey);
      
      if (themeModeString != null) {
        themeMode.value = ThemeMode.values.firstWhere(
          (mode) => mode.toString() == themeModeString,
          orElse: () => ThemeMode.system,
        );
        // 应用主题
        Get.changeThemeMode(themeMode.value);
      }
    } catch (e) {
      debugPrint('Error loading theme mode: $e');
    }
  }

  /// 切换主题模式
  Future<void> setThemeMode(ThemeMode mode) async {
    try {
      themeMode.value = mode;
      Get.changeThemeMode(mode);
      
      // 保存到本地
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeModeKey, mode.toString());
    } catch (e) {
      debugPrint('Error saving theme mode: $e');
      Get.snackbar(
        'common_error'.tr,
        'theme_change_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  /// 获取当前主题模式名称
  String get themeModeName {
    switch (themeMode.value) {
      case ThemeMode.light:
        return 'theme_light'.tr;
      case ThemeMode.dark:
        return 'theme_dark'.tr;
      case ThemeMode.system:
        return 'theme_system'.tr;
    }
  }

  /// 获取当前主题模式图标
  IconData get themeModeIcon {
    switch (themeMode.value) {
      case ThemeMode.light:
        return Icons.light_mode;
      case ThemeMode.dark:
        return Icons.dark_mode;
      case ThemeMode.system:
        return Icons.brightness_auto;
    }
  }
}

