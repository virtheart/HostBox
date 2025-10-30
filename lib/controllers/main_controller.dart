import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../config/app_colors.dart';
import '../widgets/glass_bottom_nav_bar.dart';
import '../views/home/home_page.dart';
import '../views/projects/projects_page.dart';
import '../views/databases/databases_page.dart';
import '../views/monitor/monitor_page.dart';
import '../views/profile/profile_page.dart';

/// 主控制器 - 管理底部导航和页面切换
class MainController extends GetxController {
  // 当前选中的页面索引
  final RxInt currentIndex = 0.obs;

  // 页面列表
  final List<Widget> pages = [
    const HomePage(),
    const ProjectsPage(),
    const DatabasesPage(),
    const MonitorPage(),
    const ProfilePage(),
  ];

  // 导航栏项目（支持动态翻译）
  List<NavBarItem> get navBarItems => [
    NavBarItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
      label: 'nav_home'.tr,
      color: AppColors.primary,
    ),
    NavBarItem(
      icon: Icons.folder_outlined,
      activeIcon: Icons.folder,
      label: 'nav_projects'.tr,
      color: AppColors.green,
    ),
    NavBarItem(
      icon: Icons.storage_outlined,
      activeIcon: Icons.storage,
      label: 'nav_databases'.tr,
      color: AppColors.purple,
    ),
    NavBarItem(
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics,
      label: 'nav_monitor'.tr,
      color: AppColors.cyan,
    ),
    NavBarItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: 'nav_profile'.tr,
      color: AppColors.orange,
    ),
  ];

  /// 切换页面
  void changePage(int index) {
    currentIndex.value = index;
  }
}

