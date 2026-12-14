import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/server_store.dart';
import '../navigation/app_tab.dart';
import '../navigation/tab_scope.dart';
import '../shell/app_shell.dart';
import '../theme/app_assets.dart';
import '../theme/app_colors.dart';
import '../widgets/skeletons.dart';
import '../widgets/app_background.dart';
import '../widgets/app_refresh.dart';
import '../widgets/server_offline.dart';
import 'domains_page.dart';
import 'settings_page.dart';
import 'notifications_page.dart';
import 'home/home_data.dart';
import 'home/home_widgets.dart';
import '../theme/app_icons.dart';

/// 首页：当前服务器概览 + 快捷操作 + 我的应用 + 最近动态。
///
/// 数据来自面板的 `/overview` 和 `/projects`，切换服务器后跟着刷新。
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  /// 顶部状态栏遮罩的不透明度：内容没往上滚时是 0，
  /// 让桃色渐变一直铺到状态栏，和其他页面（项目/容器/监控）保持一致；
  /// 滚动后才淡入，避免内容贴着状态栏图标。
  final ValueNotifier<double> _scrim = ValueNotifier<double>(0);

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    final next = (n.metrics.pixels / 48).clamp(0.0, 1.0);
    if ((next - _scrim.value).abs() > 0.02) _scrim.value = next;
    return false;
  }

  @override
  void dispose() {
    _scrim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(overviewProvider);
    final projectsAsync = ref.watch(projectsProvider);
    final active = ref.watch(activeServerProvider);
    final online = ref.watch(connectivityProvider).valueOrNull ?? true;
    final overview = overviewAsync.valueOrNull;
    final projects = projectsAsync.valueOrNull ?? const <ProjectSummary>[];
    final overviewError = overviewAsync.error;
    final projectsError = projectsAsync.error;
    // 网络通但密钥失效：这不是"连不上服务器"，换网络也没用，得去面板换密钥。
    final authFailed = overviewError is ApiException && overviewError.isAuth;
    final notifications =
        ref.watch(notificationsProvider).valueOrNull ??
        const <NotificationInfo>[];
    final snapshot = _snapshot(overview, projects, active);

    // 连不上时整页换成离线状态，不再把"服务器运行正常 / 00 / 0"和报错混在一起。
    if (overview == null && overviewError != null) {
      return AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
                child: _HomeHeader(
                  workspace: active?.name ?? '未选择服务器',
                  host: active?.address ?? '—',
                  connected: false,
                  offline: true,
                  unread: 0,
                  onWorkspace: () => openServersPage(context),
                ),
              ),
              Expanded(
                child: authFailed
                    ? ServerOfflineView.auth(
                        message: '$overviewError',
                        onRetry: () {
                          unawaited(ref.refresh(overviewProvider.future));
                          unawaited(ref.refresh(projectsProvider.future));
                        },
                        onSwitchServer: () => openServersPage(context),
                      )
                    : online
                    ? ServerOfflineView.server(
                        message: '$overviewError',
                        onRetry: () {
                          unawaited(ref.refresh(overviewProvider.future));
                          unawaited(ref.refresh(projectsProvider.future));
                        },
                        onSwitchServer: () => openServersPage(context),
                      )
                    : ServerOfflineView.network(
                        onRetry: () {
                          unawaited(ref.refresh(overviewProvider.future));
                          unawaited(ref.refresh(projectsProvider.future));
                        },
                        onSwitchServer: () => openServersPage(context),
                      ),
              ),
            ],
          ),
        ),
      );
    }

    return AppBackground(
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: AppRefresh(
                onRefresh: () async {
                  await Future.wait([
                    ref.refresh(overviewProvider.future),
                    ref.refresh(projectsProvider.future),
                  ]);
                },
                padding: EdgeInsets.fromLTRB(
                  22,
                  6,
                  22,
                  MediaQuery.paddingOf(context).bottom + 96,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HomeHeader(
                      workspace: active?.name ?? '未选择服务器',
                      host: active?.address ?? '—',
                      connected: overviewError == null && overview != null,
                      unread: notifications.where((n) => !n.read).length,
                      onWorkspace: () => openServersPage(context),
                    ),
                    const SizedBox(height: 20),
                    if (overviewError != null) ...[
                      _ErrorBar(
                        message: '$overviewError',
                        onRetry: () => ref.refresh(overviewProvider.future),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (overview == null && overviewAsync.isLoading)
                      const SkeletonClusterCard()
                    else
                      ClusterCard(snapshot: snapshot),
                    const SizedBox(height: 14),
                    QuickActionsRow(
                      actions: snapshot.actions,
                      onTap: (action) => _onAction(context, action),
                    ),
                    const SizedBox(height: 22),
                    SectionHeader(
                      title: '我的应用',
                      action: '查看全部',
                      onAction: () => _go(context, AppTab.projects),
                    ),
                    const SizedBox(height: 10),
                    if (projects.isEmpty && projectsAsync.isLoading)
                      const SkeletonRows(count: 2, height: 62)
                    else if (projects.isEmpty)
                      _EmptyHint(
                        text: projectsError == null
                            ? '还没有项目，去「项目」里新建一个'
                            : '$projectsError',
                        onAction: () => _go(context, AppTab.projects),
                      )
                    else
                      for (var i = 0; i < snapshot.cloudApps.length; i++) ...[
                        CloudAppCard(
                          item: snapshot.cloudApps[i],
                          onTap: () => _go(context, AppTab.projects),
                          onMore: () => _go(context, AppTab.projects),
                        ),
                        const SizedBox(height: 9),
                      ],
                    const SizedBox(height: 18),
                    SectionHeader(
                      title: '最近动态',
                      action: '查看全部',
                      onAction: () => _go(context, AppTab.projects),
                    ),
                    const SizedBox(height: 12),
                    if (snapshot.activities.isEmpty &&
                        overview == null &&
                        overviewAsync.isLoading)
                      const SkeletonShimmer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkBox(
                              width: double.infinity,
                              height: 42,
                              radius: 12,
                            ),
                            SizedBox(height: 8),
                            SkBox(
                              width: double.infinity,
                              height: 42,
                              radius: 12,
                            ),
                          ],
                        ),
                      )
                    else if (snapshot.activities.isEmpty)
                      const Text(
                        '部署项目后，这里会出现最近的变化',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.inkFaint,
                        ),
                      )
                    else
                      ActivityTimeline(items: snapshot.activities),
                  ],
                ),
              ),
            ),
            // 内容滚到状态栏下面时才淡入，别和状态栏图标叠在一起；
            // 停在顶部时这层是透明的，顶部背景和项目页一样直接铺到状态栏。
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: ValueListenableBuilder<double>(
                  valueListenable: _scrim,
                  builder: (_, opacity, _) => Opacity(
                    opacity: opacity,
                    child: Container(
                      height: MediaQuery.paddingOf(context).top + 12,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xF7FBF0E2), Color(0x00FBF0E2)],
                          stops: [0.55, 1],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onAction(BuildContext context, QuickAction action) {
    switch (action.label) {
      case '新建项目':
        _go(context, AppTab.projects);
      case '创建容器':
        _go(context, AppTab.containers);
      case '部署应用':
        _go(context, AppTab.projects);
      case '域名管理':
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const DomainsPage()));
      default:
        _toast(context, '「${action.label}」还没接');
    }
  }

  void _go(BuildContext context, AppTab tab) {
    TabScope.maybeOf(context)?.select(tab);
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
          duration: const Duration(milliseconds: 1500),
        ),
      );
  }

  /// 1 分钟负载换算成「占几核」的比例：负载 2.0 在 4 核机上就是 50%。
  double _loadRatio(Overview? overview) {
    final cores = overview?.server.cpuCores ?? 0;
    if (cores <= 0) return 0;
    return (overview?.usage.load1 ?? 0) / cores;
  }

  HomeSnapshot _snapshot(
    Overview? overview,
    List<ProjectSummary> projects,
    ServerConfig? active,
  ) {
    final counts = overview?.counts;
    final usage = overview?.usage;
    final apps = <CloudApp>[];
    for (var i = 0; i < projects.length && i < 3; i++) {
      final p = projects[i];
      final domain = p.services.isNotEmpty ? p.services.first.image : '';
      apps.add(
        CloudApp(
          name: p.title.isEmpty ? p.name : p.title,
          project: p.name,
          domain: domain.isEmpty ? '尚未部署' : domain,
          updated: '更新于 ${relativeTime(p.updatedAt)}',
          status: p.running > 0
              ? AppStatus.running
              : (p.total > 0 ? AppStatus.error : AppStatus.warning),
          icon: i.isEven ? AppAssets.appCloudBox : AppAssets.appSparkle,
        ),
      );
    }

    final activities = <ActivityItem>[];
    for (final p in projects.take(4)) {
      activities.add(
        ActivityItem(
          title: p.running > 0 ? '应用运行中' : '项目已创建',
          detail: p.title.isEmpty ? p.name : p.title,
          time: relativeTime(p.updatedAt),
          icon: p.running > 0 ? AppAssets.tlDeploy : AppAssets.tlContainer,
        ),
      );
    }

    return HomeSnapshot(
      workspace: active?.name ?? '我的工作空间',
      host: active?.address ?? '—',
      connected: true,
      projectCount: counts?.projects ?? 0,
      containerCount: counts?.running ?? 0,
      domainCount: counts?.domains ?? 0,
      load: _loadRatio(overview),
      cpu: usage?.cpu ?? 0,
      memory: usage?.mem ?? 0,
      storage: usage?.disk ?? 0,
      netRx: usage?.netRx ?? 0,
      netTx: usage?.netTx ?? 0,
      actions: const [
        QuickAction(label: '部署应用', icon: AppAssets.actionDeploy),
        QuickAction(label: '新建项目', icon: AppAssets.actionProject),
        QuickAction(label: '创建容器', icon: AppAssets.actionContainer),
        QuickAction(label: '域名管理', icon: AppAssets.actionDomain),
      ],
      cloudApps: apps,
      activities: activities,
    );
  }
}

/// 顶栏：云标、工作空间（服务器）名称、连接状态、通知、头像。
/// 头部只显示域名或 IP，不显示 https:// 和末尾的斜杠。
String _displayHost(String host) {
  var text = host.trim();
  text = text.replaceFirst(RegExp(r'^https?://'), '');
  text = text.replaceFirst(RegExp(r'/+$'), '');
  return text;
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.workspace,
    required this.host,
    required this.connected,
    required this.onWorkspace,
    this.offline = false,
    this.unread = 0,
  });

  final String workspace;
  final String host;
  final bool connected;
  final bool offline;
  final int unread;
  final VoidCallback onWorkspace;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 品牌标：和应用图标同一张橙云 logo。
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(AppAssets.logo, width: 28, height: 28),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onWorkspace,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        workspace,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const AppIcon(
                      AppIcons.arrowDown,
                      size: 18,
                      color: AppColors.ink,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: connected
                            ? AppColors.okInk
                            : AppColors.dangerInk,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    // 地址只占需要的宽度，过长时省略，状态紧跟在后面。
                    Flexible(
                      child: Text(
                        _displayHost(host),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      offline ? '连接失败' : (connected ? '已连接' : '连接中'),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        _CircleButton(
          icon: AppIcons.bell,
          badge: unread > 0,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const NotificationsPage()),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
          child: Container(
            padding: const EdgeInsets.all(1.5),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: Image.asset(
                AppAssets.avatar,
                width: 26,
                height: 26,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
          duration: const Duration(milliseconds: 1400),
        ),
      );
  }
}

/// 顶栏的铃铛：图标不带底板，右上角挂一个红点；外框留足 40 的点击区。
class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.badge = false,
  });

  final AppIconData icon;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AppIcon(icon, size: 23, color: AppColors.ink),
            if (badge)
              Positioned(
                right: 6,
                top: 7,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.dangerInk,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBar extends StatelessWidget {
  const _ErrorBar({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.dangerFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const AppIcon(AppIcons.error, size: 18, color: AppColors.dangerInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.dangerInk,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.text, required this.onAction});

  final String text;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onAction,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.glassSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x8CFFFFFF)),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
        ),
      ),
    );
  }
}
