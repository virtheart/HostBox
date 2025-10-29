import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../config/app_colors.dart';
import '../widgets/glass_bottom_nav_bar.dart';
import '../views/home/home_page.dart';
import '../views/apps/apps_page.dart';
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
    const AppsPage(),
    const DatabasesPage(),
    const MonitorPage(),
    const ProfilePage(),
  ];

  // 导航栏项目
  final List<NavBarItem> navBarItems = const [
    NavBarItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
      label: '首页',
      color: AppColors.primary,
    ),
    NavBarItem(
      icon: Icons.apps_outlined,
      activeIcon: Icons.apps,
      label: '应用',
      color: AppColors.green,
    ),
    NavBarItem(
      icon: Icons.storage_outlined,
      activeIcon: Icons.storage,
      label: '数据库',
      color: AppColors.purple,
    ),
    NavBarItem(
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics,
      label: '监控',
      color: AppColors.cyan,
    ),
    NavBarItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: '我的',
      color: AppColors.orange,
    ),
  ];

  /// 切换页面
  void changePage(int index) {
    currentIndex.value = index;
  }

  /// 获取当前页面
  Widget get currentPage => pages[currentIndex.value];
}

