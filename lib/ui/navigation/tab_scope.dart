import 'package:material_ui/material_ui.dart';

import 'app_tab.dart';

/// 让页面内部也能切 Tab（首页的「新建项目」「创建容器」直接用）。
///
/// 只往下传一个回调，页面拿不到时降级成什么都不做。
class TabScope extends InheritedWidget {
  const TabScope({super.key, required this.select, required super.child});

  final ValueChanged<AppTab> select;

  static TabScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabScope>();

  @override
  bool updateShouldNotify(TabScope oldWidget) => false;
}
