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
import 'views/deployments/deployment_detail_page.dart';
import 'views/deployments/deployment_log_page.dart';
import 'views/services/service_detail_page.dart';
import 'views/services/service_detail_controller.dart';
import 'views/services/preview_deployment_settings_page.dart';
import 'views/settings/git_providers_page.dart';
import 'views/settings/ssh_keys_page.dart';
import 'views/settings/theme_settings_page.dart';
import 'views/settings/help_center_page.dart';
import 'views/settings/about_page.dart';
import 'views/settings/certificates_page.dart';
import 'views/settings/registry_page.dart';
import 'services/application_service.dart';
import 'services/database_service.dart';
import 'services/api_client.dart';
import 'services/settings_service.dart';
import 'services/certificate_service.dart';
import 'services/registry_service.dart';

/// 应用入口
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 加载环境变量
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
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
    
    // 初始化服务
    final apiClient = Get.put(ApiClient());
    Get.put(ApplicationService(apiClient));
    Get.put(DatabaseService(apiClient));
    Get.put(SettingsService());
    Get.lazyPut(() => CertificateService());
    Get.lazyPut(() => RegistryService());
    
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
        GetPage(name: '/git-providers', page: () => const GitProvidersPage()),
        GetPage(name: '/ssh-keys', page: () => const SSHKeysPage()),
        GetPage(name: '/cluster-manage', page: () => const ClusterManagePage()),
        GetPage(name: '/theme-settings', page: () => const ThemeSettingsPage()),
        GetPage(name: '/help-center', page: () => const HelpCenterPage()),
        GetPage(name: '/about', page: () => const AboutPage()),
        GetPage(name: '/certificates', page: () => const CertificatesPage()),
        GetPage(name: '/registry', page: () => const RegistryPage()),
        GetPage(name: '/project-detail', page: () => const ProjectDetailPage()),
        GetPage(name: '/deployment-detail', page: () => const DeploymentDetailPage()),
        GetPage(name: '/deployment-log', page: () => const DeploymentLogPage()),
        GetPage(
          name: '/service-detail',
          page: () => const ServiceDetailPage(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => ServiceDetailController());
          }),
        ),
        GetPage(
          name: '/preview-deployment-settings',
          page: () => const PreviewDeploymentSettingsPage(),
        ),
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
          // 使用懒加载页面，只在切换到时才创建
          Obx(
            () => controller.getPage(controller.currentIndex.value),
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
