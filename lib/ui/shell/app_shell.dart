import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../pages/project_page.dart';

import 'package:flutter/foundation.dart';

import '../../core/providers.dart';
import '../../core/realtime.dart';
import '../navigation/app_tab.dart';
import '../navigation/tab_scope.dart';
import '../pages/servers_page.dart';
import '../pages/settings_page.dart';
import '../pages/system_page.dart';
import '../pages/project_files_page.dart';
import '../pages/alert_history_page.dart';
import '../pages/domain_log_page.dart';
import '../pages/domains_page.dart';
import '../pages/monitor_page.dart';
import '../pages/account_page.dart';
import '../pages/provision_page.dart';
import '../pages/containers_page.dart';
import '../pages/ai_settings_page.dart';
import '../widgets/container_exec_sheet.dart';
import '../pages/backup_page.dart';
import '../pages/notifications_page.dart';
import '../pages/assistant_page.dart';
import '../widgets/app_background.dart';
import '../widgets/app_bottom_bar.dart';
import '../widgets/app_toast.dart';
import 'pinhole_switcher.dart';

/// 全应用唯一的页面容器：底栏 + 页面栈 + AI 面板入口。
///
/// 页面用 [PinholeSwitcher] 的 Offstage 承载 —— 四个页面只 build 一次，
/// 切 Tab 时只是换索引，页面的 State（滚动位置、筛选条件、输入内容…）都保留。
///
/// 一台服务器都没有时，整个界面就是服务器页，底栏先不出现。
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  AppTab _current = AppTab.home;
  Timer? _heartbeatTimer;
  Timer? _renewTimer;
  DateTime? _lastBack;

  /// 调试直达：iOS 模拟器没法脚本点击，用
  /// `--dart-define=HB_START_PAGE=settings|system|audit` 直接打开某一页截图。
  /// 只在 debug 构建生效，release 里是空字符串，什么都不做。
  static const _startPage = String.fromEnvironment('HB_START_PAGE');
  bool _jumped = false;

  Future<void> _jumpIfAsked() async {
    if (_jumped || !kDebugMode || _startPage.isEmpty) return;
    _jumped = true;
    if (_startPage == 'files') {
      final api = ref.read(apiProvider);
      if (api == null) return;
      try {
        final list = await api.projects();
        if (list.isEmpty || !mounted) return;
        final p = list.first;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProjectFilesPage(
              projectId: p.id,
              projectName: p.name,
              projectTitle: p.title,
            ),
          ),
        );
      } catch (_) {
        // 调试入口失败不影响正常使用
      }
      return;
    }
    if (_startPage == 'exec') {
      final api = ref.read(apiProvider);
      if (api == null) return;
      // 容器 id 每次重建都会变，这里按名字在列表里现取，别写死。
      final list = await api.containers();
      if (!mounted || list.isEmpty) return;
      final c = list.first;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            backgroundColor: const Color(0xFFFCF7EF),
            body: SafeArea(
              child: SizedBox(
                height: 620,
                child: ContainerExecSheet(
                  id: c.id,
                  name: c.name,
                  initialCommand: 'uname -a && ls -la /usr/share/nginx/html',
                ),
              ),
            ),
          ),
        ),
      );
      return;
    }
    if (_startPage == 'project') {
      final api = ref.read(apiProvider);
      if (api == null) return;
      final list = await api.projects();
      if (!mounted || list.isEmpty) return;
      final p = list.first;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            backgroundColor: Colors.transparent,
            body: ProjectPage(id: p.id, title: p.title),
          ),
        ),
      );
      return;
    }
    final Widget? page = switch (_startPage) {
      'settings' => const SettingsPage(),
      'system' => const SystemPage(),
      'audit' => const AuditPage(),
      'alertHistory' => const AlertHistoryPage(),
      'domainLog' => const DomainLogPage(host: 'demo.hostbox.virtheart.com'),
      'domains' => const DomainsPage(),
      'monitor' => const MonitorPage(),
      'containers' => const ContainersPage(),
      'assistant' => const AssistantPage(),
      'notifications' => const NotificationsPage(),
      'backup' => const BackupPage(),
      'account' => const AccountPage(),
      'provision' => const ProvisionPage(),
      'ai' => const AiSettingsPage(),
      _ => null,
    };
    if (page == null) return;
    final target = page;
    // 调试直达时套一层透明 Scaffold：Tab 页平时有外壳撑着，
    // 直接 push 上来会退化成 Flutter 的默认文字样式（黄下划线）。
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.transparent,
          body: target,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _heartbeat(),
    );
    // 登录令牌 7 天有效，快到期就悄悄换一张：启动时查一次，之后每 6 小时查一次，
    // 从后台切回来也查一次，正常使用不会被动掉线。
    _renewTimer = Timer.periodic(
      const Duration(hours: 6),
      (_) => _renewSessions(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _renewSessions());
  }

  /// 让服务器列表把快到期的令牌换新（断网等临时失败不影响页面）。
  void _renewSessions() {
    if (!mounted) return;
    unawaited(ref.read(serversProvider.notifier).renewExpiring());
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _renewTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _heartbeat();
      _renewSessions();
    }
  }

  /// 定时把首页/项目列表的数据换成新的，并通知容器、监控页静默刷新。
  void _heartbeat() {
    if (!mounted) return;
    if ((ref.read(serversProvider).valueOrNull ?? const []).isEmpty) return;
    ref.read(heartbeatProvider.notifier).state++;
    unawaited(ref.refresh(overviewProvider.future));
    unawaited(ref.refresh(projectsProvider.future));
  }

  void _select(AppTab tab) {
    if (tab == _current) return;
    HapticFeedback.selectionClick();
    setState(() => _current = tab);
  }

  void _openAi() {
    HapticFeedback.mediumImpact();
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AssistantPage()));
  }

  @override
  Widget build(BuildContext context) {
    // 网络从断开恢复时自动重新拉一次数据，用户不用手动点重试。
    ref.listen(connectivityProvider, (prev, next) {
      if (prev?.valueOrNull == false && next.valueOrNull == true) _heartbeat();
    });
    // 面板每 5 秒推一次首页和项目数据，收到就直接更新，不再等轮询。
    ref.listen(realtimeProvider, (prev, next) {
      final event = next.valueOrNull;
      if (event == null) return;
      switch (event) {
        case OverviewEvent():
          ref.read(overviewProvider.notifier).push(event.data);
        case ProjectsEvent():
          ref.read(projectsProvider.notifier).push(event.items);
        case NotificationEvent():
          ref.invalidate(notificationsProvider);
      }
    });
    final servers = ref.watch(serversProvider);
    if (servers.valueOrNull?.isNotEmpty ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpIfAsked());
    }
    return servers.when(
      loading: () => const Scaffold(
        backgroundColor: Colors.transparent,
        body: AppBackground(child: SizedBox.expand()),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: Colors.transparent,
        body: AppBackground(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                '读取服务器列表失败：$error',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),
        ),
      ),
      data: (list) {
        if (list.isEmpty) return const ServersPage();
        // 已经在首页这一层了，返回手势不该一下就把应用退到桌面：
        // 第一次只提示，2 秒内再返回一次才真正退出。
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            final now = DateTime.now();
            final last = _lastBack;
            _lastBack = now;
            if (last != null && now.difference(last).inMilliseconds < 2000) {
              SystemNavigator.pop();
              return;
            }
            AppToast.show(context, '再返回一次退出应用');
          },
          child: Scaffold(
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
      builder: (_) => ServersPage(onDone: () => Navigator.of(context).pop()),
    ),
  );
}
