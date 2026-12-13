import 'package:material_ui/material_ui.dart';

import 'ui/shell/app_shell.dart';
import 'ui/theme/app_colors.dart';

/// 应用根：只负责主题与首页，页面结构都在 [AppShell] 里。
class HostboxApp extends StatelessWidget {
  const HostboxApp({super.key});

  /// 全局配色基准都在 [AppColors] 里，这里只引用。
  static const seed = AppColors.accent;
  static const canvas = AppColors.canvas;

  /// 全局字体在 pubspec 里注册成 MiSans（小米那套）。
  static const fontFamily = 'MiSans';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hostbox',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: fontFamily,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: canvas,
      ),
      home: const AppShell(),
    );
  }
}
