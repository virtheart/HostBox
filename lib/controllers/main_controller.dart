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

  // 页面缓存映射（懒加载）
  final Map<int, Widget> _pageCache = {};

  /// 获取当前页面（懒加载）
  Widget getPage(int index) {
    // 如果页面已缓存，直接返回
    if (_pageCache.containsKey(index)) {
      return _pageCache[index]!;
    }

    // 创建新页面并缓存
    Widget page;
    switch (index) {
      case 0:
        page = const HomePage();
        break;
      case 1:
        page = const ProjectsPage();
        break;
      case 2:
        page = const DatabasesPage();
        break;
      case 3:
        page = const MonitorPage();
        break;
      case 4:
        page = const ProfilePage();
        break;
      default:
        page = const HomePage();
    }
    
    _pageCache[index] = page;
    return page;
  }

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
      color: AppColors.primary,
    ),
    NavBarItem(
      icon: Icons.storage_outlined,
      activeIcon: Icons.storage,
      label: 'nav_databases'.tr,
      color: AppColors.primary,
    ),
    NavBarItem(
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics,
      label: 'nav_monitor'.tr,
      color: AppColors.primary,
    ),
    NavBarItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: 'nav_profile'.tr,
      color: AppColors.primary,
    ),
  ];

  /// 切换页面
  void changePage(int index) {
    currentIndex.value = index;
  }
}

