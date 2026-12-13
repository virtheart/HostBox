import 'package:material_ui/material_ui.dart';

import '../navigation/app_tab.dart';
import '../navigation/tab_scope.dart';
import '../theme/app_assets.dart';
import '../theme/app_colors.dart';
import '../widgets/app_background.dart';
import 'home/home_data.dart';
import 'home/home_widgets.dart';

/// 首页：当前服务器概览 + 快捷操作 + 我的应用 + 最近动态。
///
/// 数据现在来自 [demoHome]，接后端时把 snapshot 换掉即可。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    const snapshot = demoHome;

    return AppBackground(
      child: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: ClipRect(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  22,
                  6,
                  22,
                  MediaQuery.paddingOf(context).bottom + 96,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _HomeHeader(snapshot: snapshot),
                    const SizedBox(height: 20),
                    const ClusterCard(snapshot: snapshot),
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
                    for (final app in snapshot.cloudApps) ...[
                      CloudAppCard(
                        item: app,
                        onTap: () => _toast(context, '「${app.name}」详情还没接'),
                        onMore: () => _toast(context, '更多操作还没接'),
                      ),
                      const SizedBox(height: 9),
                    ],
                    const SizedBox(height: 18),
                    SectionHeader(
                      title: '最近动态',
                      action: '查看全部',
                      onAction: () => _toast(context, '动态中心还没接'),
                    ),
                    const SizedBox(height: 12),
                    ActivityTimeline(items: snapshot.activities),
                  ],
                ),
              ),
            ),
          ),
          // 内容滚到状态栏下面时淡出，别和状态栏图标叠在一起。
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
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
        ],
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
        _toast(context, '部署流程还没接');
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
}

/// 顶栏：云标、工作空间（服务器）名称、连接状态、通知、头像。
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.snapshot});

  final HomeSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 云标：橙色渐变的云，不带底板，和设计稿一致。
        ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.accentLight, AppColors.accent],
          ).createShader(rect),
          child: const Icon(Icons.cloud_rounded, size: 26, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _noop(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      snapshot.workspace,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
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
                        color: snapshot.connected
                            ? AppColors.okInk
                            : AppColors.dangerInk,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${snapshot.host} · ${snapshot.connected ? '已连接' : '未连接'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
          icon: Icons.notifications_none_rounded,
          badge: true,
          onTap: () => _noop(context),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: () => _noop(context),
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

  void _noop(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('这个入口还没接'),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(16, 0, 16, 84),
          duration: Duration(milliseconds: 1400),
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

  final IconData icon;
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
            Icon(icon, size: 23, color: AppColors.ink),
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
