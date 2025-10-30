import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 语言控制器
class LanguageController extends GetxController {
  static const String _languageKey = 'app_language';
  
  // 当前语言
  final Rx<Locale> currentLocale = const Locale('zh', 'CN').obs;
  
  // 支持的语言列表
  final List<LanguageOption> supportedLanguages = [
    LanguageOption(
      locale: const Locale('zh', 'CN'),
      name: '简体中文',
      englishName: 'Simplified Chinese',
      flag: '🇨🇳',
    ),
    LanguageOption(
      locale: const Locale('en', 'US'),
      name: 'English',
      englishName: 'English',
      flag: '🇺🇸',
    ),
  ];

  @override
  void onInit() {
    super.onInit();
  }

  @override
  void onReady() {
    super.onReady();
    // 应用渲染完成后加载保存的语言设置
    _loadSavedLanguage();
  }

  /// 加载保存的语言设置
  Future<void> _loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString(_languageKey);
      
      if (languageCode != null) {
        final locale = _parseLocale(languageCode);
        if (locale != null) {
          currentLocale.value = locale;
          Get.updateLocale(locale);
        }
      }
    } catch (e) {
      print('加载语言设置失败: $e');
    }
  }

  /// 切换语言
  Future<void> changeLanguage(Locale locale) async {
    try {
      currentLocale.value = locale;
      Get.updateLocale(locale);
      
      // 保存语言设置
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, '${locale.languageCode}_${locale.countryCode}');
      
      // 显示成功提示
      Get.snackbar(
        'language_change_success'.tr,
        '',
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      print('切换语言失败: $e');
    }
  }

  /// 解析语言代码
  Locale? _parseLocale(String languageCode) {
    final parts = languageCode.split('_');
    if (parts.length == 2) {
      return Locale(parts[0], parts[1]);
    }
    return null;
  }

  /// 获取当前语言选项
  LanguageOption get currentLanguageOption {
    return supportedLanguages.firstWhere(
      (lang) => lang.locale == currentLocale.value,
      orElse: () => supportedLanguages.first,
    );
  }

  /// 判断是否为中文
  bool get isZhCN => currentLocale.value == const Locale('zh', 'CN');
  
  /// 判断是否为英文
  bool get isEnUS => currentLocale.value == const Locale('en', 'US');
}

/// 语言选项
class LanguageOption {
  final Locale locale;
  final String name;
  final String englishName;
  final String flag;

  LanguageOption({
    required this.locale,
    required this.name,
    required this.englishName,
    required this.flag,
  });
}

