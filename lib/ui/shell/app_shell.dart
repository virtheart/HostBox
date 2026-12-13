import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../navigation/app_tab.dart';
import '../navigation/tab_scope.dart';
import '../pages/servers_page.dart';
import '../widgets/ai_sheet.dart';
import '../widgets/app_bottom_bar.dart';
import 'pinhole_switcher.dart';

/// 全应用唯一的页面容器：底栏 + 页面栈 + AI 面板入口。
///
/// 页面用 [PinholeSwitcher] 的 Offstage 承载 —— 四个页面只 build 一次，
/// 切 Tab 时只是换索引，页面的 State（滚动位置、筛选条件、输入内容…）都保留。
///
/// 一台服务器都没有时，整个界面就是服务器页，底栏先不出现。
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppTab _current = AppTab.home;

  void _select(AppTab tab) {
    if (tab == _current) return;
    HapticFeedback.selectionClick();
    setState(() => _current = tab);
  }

  void _openAi() {
    HapticFeedback.mediumImpact();
    showAiSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HostboxState.instance,
      builder: (context, _) {
        if (HostboxState.instance.servers.isEmpty) {
          return const Scaffold(
            backgroundColor: Colors.transparent,
            body: ServersPage(),
          );
        }
        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: TabScope(
            select: _select,
            child: PinholeSwitcher(
              index: _current.index,
              children: [for (final tab in AppTab.values) tab.page],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: AppBottomBar(
              current: _current,
              onSelected: _select,
              onAi: _openAi,
            ),
          ),
        );
      },
    );
  }
}

/// 首页顶部的服务器名称点击后进入服务器页。
void openServersPage(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ServersPage(
        onDone: () => Navigator.of(context).pop(),
      ),
    ),
  );
}
