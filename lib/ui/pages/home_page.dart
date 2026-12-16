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
import '../widgets/app_bottom_bar.dart';
import '../widgets/app_refresh.dart';
import '../widgets/app_toast.dart';
import '../widgets/create_project_sheet.dart';
import '../widgets/server_offline.dart';
import 'app_store_page.dart';
import 'domains_page.dart';
import 'images_page.dart';
import 'project_page.dart';
import 'settings_page.dart';
import 'system_page.dart';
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
    final notificationsAsync = ref.watch(notificationsProvider);
    final notifications =
        notificationsAsync.valueOrNull ?? const <NotificationInfo>[];
    final update = ref.watch(updateInfoProvider).valueOrNull;
    final dismissedUpdate = ref.watch(dismissedUpdateVersionProvider);
    final snapshot = _snapshot(overview, projects, notifications, active);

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

    final narrow = MediaQuery.sizeOf(context).width < 380;
    final hPad = narrow ? 16.0 : 22.0;

    return AppBackground(
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: AppRefresh(
                onRefresh: () async {
                  ref.invalidate(updateInfoProvider);
                  await Future.wait([
                    ref.read(overviewProvider.notifier).silentRefresh(),
                    ref.read(projectsProvider.notifier).silentRefresh(),
                    ref.read(notificationsProvider.notifier).silentRefresh(),
                  ]);
                },
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  6,
                  hPad,
                  MediaQuery.paddingOf(context).bottom +
                      AppBottomBar.contentBottomInset,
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
                    const SizedBox(height: 16),
                    if (update != null &&
                        update.available &&
                        dismissedUpdate != update.latest) ...[
                      _UpdateBannerCard(
                        update: update,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SystemPage(),
                          ),
                        ),
                        onDismiss: () {
                          ref
                                  .read(dismissedUpdateVersionProvider.notifier)
                                  .state =
                              update.latest;
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (overviewError != null) ...[
                      _ErrorBar(
                        message: '$overviewError',
                        onRetry: () => ref.refresh(overviewProvider.future),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (!overviewAsync.hasValue && overviewAsync.isLoading)
                      const SkeletonClusterCard()
                    else
                      ClusterCard(
                        snapshot: snapshot,
                        onProjectsTap: () => _go(context, AppTab.projects),
                        onContainersTap: () => _go(context, AppTab.containers),
                        onDomainsTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const DomainsPage(),
                          ),
                        ),
                        onMonitorTap: () => _go(context, AppTab.monitor),
                      ),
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
                    if (!projectsAsync.hasValue && projectsAsync.isLoading)
                      const SkeletonRows(count: 2, height: 62)
                    else if (projects.isEmpty)
                      _EmptyHint(
                        text: projectsError == null
                            ? '还没有应用或项目，点这里去应用商店一键部署'
                            : '$projectsError',
                        onAction: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AppStorePage(),
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < snapshot.cloudApps.length; i++) ...[
                        CloudAppCard(
                          item: snapshot.cloudApps[i],
                          onTap: () => _openApp(context, snapshot.cloudApps[i]),
                          onMore: () => _openApp(context, snapshot.cloudApps[i]),
                        ),
                        const SizedBox(height: 9),
                      ],
                    const SizedBox(height: 18),
                    SectionHeader(
                      title: '最近动态',
                      action: '查看全部',
                      onAction: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NotificationsPage(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (!notificationsAsync.hasValue &&
                        !overviewAsync.hasValue &&
                        (notificationsAsync.isLoading ||
                            overviewAsync.isLoading))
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

  void _openApp(BuildContext context, CloudApp app) {
    final id = app.projectId;
    if (id == null) {
      _go(context, AppTab.projects);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectPage(id: id, title: app.name),
      ),
    );
  }

  void _onAction(BuildContext context, QuickAction action) {
    switch (action.label) {
      case '应用商店':
      case '部署应用':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AppStorePage()),
        );
      case '新建项目':
        unawaited(showCreateProjectSheet(context, ref));
      case '域名管理':
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const DomainsPage()));
      case '镜像管理':
      case '创建容器':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ImagesPage()),
        );
      default:
        AppToast.show(context, '「${action.label}」还没接');
    }
  }

  void _go(BuildContext context, AppTab tab) {
    TabScope.maybeOf(context)?.select(tab);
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
    List<NotificationInfo> notifications,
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
          projectId: p.id,
          name: p.title.isEmpty ? p.name : p.title,
          project: p.name,
          domain: domain.isEmpty ? '尚未部署' : domain,
          updated: '更新于 ${relativeTime(p.updatedAt)}',
          status: mapProjectPhaseToAppStatus(p.effectivePhase),
          statusLabel: p.effectiveStatusText,
          statusReason: p.statusReason,
          icon: i.isEven ? AppAssets.appCloudBox : AppAssets.appSparkle,
        ),
      );
    }

    final activities = <ActivityItem>[];
    if (notifications.isNotEmpty) {
      for (final n in notifications.take(4)) {
        activities.add(
          ActivityItem(
            title: n.title,
            detail: n.body,
            time: relativeTime(n.createdAt.toIso8601String()),
            icon: n.title.contains('镜像')
                ? AppAssets.tlImage
                : (n.kind == 'alert' || n.title.contains('容器')
                    ? AppAssets.tlContainer
                    : AppAssets.tlDeploy),
          ),
        );
      }
    } else {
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
    }

    final health = computeClusterHealth(overview: overview, projects: projects);
    final healthLevel = health.level;
    final healthTitle = health.title;
    final healthSubtitle = health.subtitle;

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
      healthLevel: healthLevel,
      healthTitle: healthTitle,
      healthSubtitle: healthSubtitle,
      actions: const [
        QuickAction(label: '应用商店', icon: AppAssets.actionDeploy),
        QuickAction(label: '新建项目', icon: AppAssets.actionProject),
        QuickAction(label: '域名管理', icon: AppAssets.actionDomain),
        QuickAction(label: '镜像管理', icon: AppAssets.actionContainer),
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

/// 将后端统一项目生命周期阶段映射为首页状态胶囊枚举。
AppStatus mapProjectPhaseToAppStatus(String phase) => switch (phase) {
  'deploying' || 'upgrading' || 'restarting' || 'stopping' =>
    AppStatus.progressing,
  'running' => AppStatus.running,
  'degraded' => AppStatus.warning,
  'error' || 'failed' => AppStatus.error,
  'stopped' => AppStatus.stopped,
  _ => AppStatus.draft,
};

/// 计算首页顶部健康状态条：部署中展示进度而不误报异常，手动停止/未部署不报异常。
({AppStatus level, String title, String subtitle}) computeClusterHealth({
  required Overview? overview,
  required List<ProjectSummary> projects,
}) {
  if (overview != null && !overview.server.dockerOk) {
    return (
      level: AppStatus.error,
      title: 'Docker 服务异常',
      subtitle: '容器与项目部署暂时不可用',
    );
  }
  final errorProjects = projects.where((p) => p.isErrorPhase).toList();
  if (errorProjects.isNotEmpty) {
    final first = errorProjects.first;
    final sub = first.statusReason.isNotEmpty
        ? first.statusReason
        : '点击下方异常应用查看日志排查';
    return (
      level: AppStatus.error,
      title: '有 ${errorProjects.length} 个项目异常',
      subtitle: sub,
    );
  }
  final degradedProjects = projects.where((p) => p.isDegradedPhase).toList();
  if (degradedProjects.isNotEmpty) {
    final first = degradedProjects.first;
    final sub = first.statusReason.isNotEmpty
        ? first.statusReason
        : '部分容器已停止，点击查看详情';
    return (
      level: AppStatus.warning,
      title: '有 ${degradedProjects.length} 个项目部分未运行',
      subtitle: sub,
    );
  }
  final busyProjects = projects.where((p) => p.isBusyPhase).toList();
  if (busyProjects.isNotEmpty) {
    final first = busyProjects.first;
    final name = first.title.isEmpty ? first.name : first.title;
    return (
      level: AppStatus.progressing,
      title: busyProjects.length == 1
          ? '$name ${first.effectiveStatusText}'
          : '正在处理 ${busyProjects.length} 个项目…',
      subtitle: '正在后台拉取镜像或调整容器，请稍候',
    );
  }
  final usage = overview?.usage;
  if ((usage?.cpu ?? 0) >= 0.85 ||
      (usage?.mem ?? 0) >= 0.85 ||
      (usage?.disk ?? 0) >= 0.90) {
    return (
      level: AppStatus.warning,
      title: '服务器资源偏高',
      subtitle: '点击资源环查看详细趋势与告警',
    );
  }
  return (
    level: AppStatus.running,
    title: '服务器运行正常',
    subtitle: '一切运行良好，继续保持',
  );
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

class _UpdateBannerCard extends StatelessWidget {
  const _UpdateBannerCard({
    required this.update,
    required this.onTap,
    required this.onDismiss,
  });

  final UpdateInfo update;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final notes = update.notes.trim().replaceAll('\n', ' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 11, 10, 11),
      decoration: BoxDecoration(
        color: AppColors.warnFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warnInk.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: const AppIcon(
              AppIcons.server,
              size: 16,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '发现面板新版本 v${update.latest}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '当前 v${update.current}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.warnInk,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notes.isEmpty ? '点击查看更新说明并一键升级面板' : notes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                '去更新',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onAccent,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onDismiss,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: AppIcon(
                AppIcons.close,
                size: 14,
                color: AppColors.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
