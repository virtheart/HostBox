import 'package:flutter/material.dart';

/// 应用配色方案
class AppColors {
  AppColors._();

  // 主题色
  static const Color primary = Color(0xFF1677FF); // blue

  // 辅助颜色
  static const Color purple = Color(0xFF722ED1);
  static const Color cyan = Color(0xFF13C2C2);
  static const Color green = Color(0xFF52C41A);
  static const Color magenta = Color(0xFFEB2F96);
  static const Color pink = Color(0xFFEB2F96);
  static const Color red = Color(0xFFF5222D);
  static const Color orange = Color(0xFFFA8C16);
  static const Color yellow = Color(0xFFFADB14);
  static const Color volcano = Color(0xFFFA541C);
  static const Color geekblue = Color(0xFF2F54EB);
  static const Color gold = Color(0xFFFAAD14);
  static const Color lime = Color(0xFFA0D911);

  // 中性色 - 亮色主题
  static const Color background = Color(0xFFF5F5F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF262626);
  static const Color textSecondary = Color(0xFF8C8C8C);
  static const Color textDisabled = Color(0xFFBFBFBF);
  static const Color border = Color(0xFFD9D9D9);

  // 中性色 - 暗色主题
  static const Color backgroundDark = Color(0xFF1A1A1A);
  static const Color surfaceDark = Color(0xFF2A2A2A);
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFFB3B3B3);
  static const Color borderDark = Color(0xFF434343);

  // 导航栏颜色（支持透明度）
  static Color get navBarBackground => Colors.white.withValues(alpha: 0.8);
  static Color get navBarBackgroundDark => Colors.black.withValues(alpha: 0.7);

  // 渐变色
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, geekblue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient glassGradient = LinearGradient(
    colors: [
      Color(0x40FFFFFF),
      Color(0x20FFFFFF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ========== 主题适配方法 ==========
  
  /// 根据当前主题获取背景色
  static Color getBackground(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark 
        ? backgroundDark 
        : background;
  }

  /// 根据当前主题获取表面色
  static Color getSurface(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark 
        ? surfaceDark 
        : surface;
  }

  /// 根据当前主题获取主要文本颜色
  static Color getTextPrimary(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark 
        ? textPrimaryDark 
        : textPrimary;
  }

  /// 根据当前主题获取次要文本颜色
  static Color getTextSecondary(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark 
        ? textSecondaryDark 
        : textSecondary;
  }

  /// 根据当前主题获取边框颜色
  static Color getBorder(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark 
        ? borderDark 
        : border;
  }

  /// 根据当前主题获取渐变背景
  static LinearGradient getBackgroundGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark 
          ? [
              primary.withValues(alpha: 0.1),
              backgroundDark,
            ]
          : [
              primary.withValues(alpha: 0.05),
              surface,
            ],
    );
  }
}

