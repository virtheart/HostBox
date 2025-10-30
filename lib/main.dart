import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'config/app_theme.dart';
import 'controllers/main_controller.dart';
import 'controllers/language_controller.dart';
import 'translations/app_translations.dart';
import 'widgets/glass_bottom_nav_bar.dart';
import 'views/user_detail/user_detail_page.dart';
import 'views/language_settings/language_settings_page.dart';
import 'views/cluster/cluster_manage_page.dart';
import 'views/projects/project_detail_page.dart';

/// 应用入口
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 加载环境变量
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('⚠️ .env 文件加载失败: $e');
    debugPrint('请确保已创建 .env 文件并配置 Dokploy API 密钥');
  }

  // 设置系统UI样式
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // 设置沉浸式导航栏
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
  );

  runApp(const DokployMobileApp());
}

/// Dokploy Mobile 应用
class DokployMobileApp extends StatelessWidget {
  const DokployMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 初始化语言控制器
    Get.put(LanguageController());
    
    return GetMaterialApp(
      title: 'Dokploy Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      
      // 国际化配置
      translations: AppTranslations(),
      locale: const Locale('zh', 'CN'), // 默认简体中文
      fallbackLocale: const Locale('zh', 'CN'),
      
      home: const MainPage(),
      defaultTransition: Transition.fade,
      transitionDuration: const Duration(milliseconds: 300),
      
      // 路由配置
      getPages: [
        GetPage(
          name: '/user-detail',
          page: () => UserDetailPage(userModel: Get.arguments),
        ),
        GetPage(name: '/language-settings', page: () => const LanguageSettingsPage()),
        GetPage(name: '/cluster-manage', page: () => const ClusterManagePage()),
        GetPage(name: '/project-detail', page: () => const ProjectDetailPage()),
      ],
    );
  }
}

/// 主页面 - 包含底部导航
class MainPage extends StatelessWidget {
  const MainPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 初始化主控制器
    final MainController controller = Get.put(MainController());

    return Scaffold(
      body: Stack(
        children: [
          // 使用 IndexedStack 保持页面状态
          Obx(
            () => IndexedStack(
              index: controller.currentIndex.value,
              children: controller.pages,
            ),
          ),
          // 悬浮的底部导航栏
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Obx(
              () => GlassBottomNavBar(
                currentIndex: controller.currentIndex.value,
                onTap: controller.changePage,
                items: controller.navBarItems,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
