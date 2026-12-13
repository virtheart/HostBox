import 'package:material_ui/material_ui.dart';

import '../pages/containers_page.dart';
import '../pages/home_page.dart';
import '../pages/monitor_page.dart';
import '../pages/projects_page.dart';

/// 底部导航的四个 Tab。枚举顺序就是底栏从左到右的顺序。
///
/// 右侧那个 AI 按钮不是 Tab（它是随时可唤起的动作），所以不放进枚举里；
/// 想加/删页面只改这里，底栏、页面栈、顺序会一起跟着变。
enum AppTab { home, projects, containers, monitor }

extension AppTabSpec on AppTab {
  String get label => switch (this) {
    AppTab.home => '首页',
    AppTab.projects => '项目',
    AppTab.containers => '容器',
    AppTab.monitor => '监控',
  };

  IconData get icon => switch (this) {
    AppTab.home => Icons.home_outlined,
    AppTab.projects => Icons.folder_outlined,
    AppTab.containers => Icons.inventory_2_outlined,
    AppTab.monitor => Icons.monitor_heart_outlined,
  };

  IconData get activeIcon => switch (this) {
    AppTab.home => Icons.home_rounded,
    AppTab.projects => Icons.folder_rounded,
    AppTab.containers => Icons.inventory_2_rounded,
    AppTab.monitor => Icons.monitor_heart_rounded,
  };

  /// 该 Tab 对应的页面实例。
  Widget get page => switch (this) {
    AppTab.home => const HomePage(),
    AppTab.projects => const ProjectsPage(),
    AppTab.containers => const ContainersPage(),
    AppTab.monitor => const MonitorPage(),
  };
}
