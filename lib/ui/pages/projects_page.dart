import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/app_toast.dart';
import '../widgets/create_project_sheet.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/skeletons.dart';
import '../widgets/underline_tabs.dart';
import 'app_store_page.dart';
import 'project_page.dart';

/// 项目：按「全部 / 开发 / 测试 / 生产」分段列出面板上的项目，点进去看画布、部署和日志。
class ProjectsPage extends ConsumerStatefulWidget {
  const ProjectsPage({super.key});

  @override
  ConsumerState<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends ConsumerState<ProjectsPage> {
  static const _tabs = ['全部', '开发', '测试', '生产'];
  static const _envs = ['dev', 'test', 'prod'];

  int _tab = 0;
  bool _batchBusy = false;

  Future<void> _create() async {
    await showCreateProjectSheet(context, ref);
  }

  Future<bool?> _askConfirm({
    required String title,
    required String message,
    required String confirm,
    AppIconData? icon,
    bool danger = true,
  }) => showAppConfirmDialog(
    context,
    title: title,
    message: message,
    confirmLabel: confirm,
    icon: icon ?? (danger ? AppIcons.delete : AppIcons.stopCircle),
    tone: danger ? AppDialogTone.danger : AppDialogTone.accent,
  );

  Future<void> _runProjectAction(ProjectSummary project, String action) async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    final title = project.title.isEmpty ? project.name : project.title;
    try {
      if (action == 'env') {
        await _changeEnv(project);
        return;
      }
      if (action == 'rename') {
        await _renameProject(project);
        return;
      }
      if (action == 'delete') {
        final ok = await _askConfirm(
          title: '删除项目？',
          message: '确定删除「$title」吗？项目里的容器、网络和数据卷都会被永久移除。',
          confirm: '确认删除',
        );
        if (ok != true || !mounted) return;
        await api.deleteProject(project.id);
        if (!mounted) return;
        unawaited(ref.read(projectsProvider.notifier).silentRefresh());
        unawaited(ref.read(overviewProvider.notifier).silentRefresh());
        unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
        AppToast.show(context, '已删除「$title」');
        return;
      }
      if (action == 'stop') {
        final ok = await _askConfirm(
          title: '停止项目？',
          message: '确定停止「$title」下的所有运行中服务吗？',
          confirm: '确认停止',
        );
        if (ok != true || !mounted) return;
        await api.stop(project.id);
        if (!mounted) return;
        unawaited(ref.read(projectsProvider.notifier).silentRefresh());
        unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
        AppToast.show(context, '正在停止「$title」…');
        return;
      }

      final job = switch (action) {
        'restart' => await api.restartProject(project.id),
        _ => await api.deploy(project.id),
      };
      if (!mounted) return;
      unawaited(ref.read(projectsProvider.notifier).silentRefresh());
      unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProjectPage(
            id: project.id,
            title: title,
            initialJob: job,
          ),
        ),
      );
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    }
  }

  Future<void> _openProjectSheet(ProjectSummary project) async {
    final name = project.title.isEmpty ? project.name : project.title;
    final hasRunning = project.running > 0;
    final hasServices = project.total > 0;
    final jobBusy = project.job?.running == true;

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _grabber(),
              const SizedBox(height: 14),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                jobBusy
                    ? '当前正在${project.job!.kindLabel}…'
                    : '${project.running}/${project.total} 个服务运行中',
                style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 12),
              _SheetActionTile(
                icon: AppIcons.rocket,
                label: hasRunning ? '重新部署' : '部署启动',
                hint: hasServices ? '构建或启动项目中的服务' : '项目暂无服务，请先添加节点',
                enabled: hasServices && !jobBusy,
                onTap: () => Navigator.pop(ctx, 'deploy'),
              ),
              _SheetActionTile(
                icon: AppIcons.refresh,
                label: '重启项目',
                hint: hasRunning ? '重启正在运行的容器服务' : '项目尚未启动，无法重启',
                enabled: hasRunning && !jobBusy,
                onTap: () => Navigator.pop(ctx, 'restart'),
              ),
              _SheetActionTile(
                icon: AppIcons.stopCircle,
                label: '停止项目',
                hint: hasRunning ? '停止当前运行的服务（数据保留）' : '项目当前未运行',
                enabled: hasRunning && !jobBusy,
                onTap: () => Navigator.pop(ctx, 'stop'),
              ),
              _SheetActionTile(
                icon: AppIcons.edit,
                label: '重命名项目',
                hint: '修改显示名称（不影响容器和目录）',
                onTap: () => Navigator.pop(ctx, 'rename'),
              ),
              _SheetActionTile(
                icon: AppIcons.edit,
                label: '切换环境分组',
                hint: '当前属于${envLabel(project.env)}环境',
                onTap: () => Navigator.pop(ctx, 'env'),
              ),
              _SheetActionTile(
                icon: AppIcons.delete,
                label: '删除项目',
                hint: '永久移除容器、网络、数据卷和目录',
                danger: true,
                enabled: !jobBusy,
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    await _runProjectAction(project, action);
  }

  Future<void> _openBatchMenu(List<ProjectSummary> projects) async {
    final runningCount = projects.where((p) => p.running > 0).length;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _grabber(),
              const SizedBox(height: 14),
              const Text(
                '批量管理项目',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              _SheetActionTile(
                icon: AppIcons.stopCircle,
                label: '停止所有运行中项目',
                hint: runningCount > 0 ? '将停止 $runningCount 个运行中的项目' : '当前没有运行中的项目',
                enabled: runningCount > 0 && !_batchBusy,
                onTap: () => Navigator.pop(ctx, 'stopAll'),
              ),
              _SheetActionTile(
                icon: AppIcons.delete,
                label: '删除所有项目',
                hint: '永久删除全部 ${projects.length} 个项目及其数据',
                danger: true,
                enabled: projects.isNotEmpty && !_batchBusy,
                onTap: () => Navigator.pop(ctx, 'deleteAll'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    final api = ref.read(apiProvider);
    if (api == null) return;

    if (action == 'stopAll') {
      final ok = await _askConfirm(
        title: '停止所有项目？',
        message: '确定停止全部 $runningCount 个运行中的项目吗？数据与配置会保留。',
        confirm: '确认停止全部',
      );
      if (ok != true || !mounted) return;
      setState(() => _batchBusy = true);
      try {
        final r = await api.stopAllProjects();
        if (!mounted) return;
        unawaited(ref.read(projectsProvider.notifier).silentRefresh());
        unawaited(ref.read(overviewProvider.notifier).silentRefresh());
        unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
        AppToast.show(context, '已下发停止：${r['started'] ?? 0} 个项目');
      } catch (e) {
        if (mounted) AppToast.show(context, '$e');
      } finally {
        if (mounted) setState(() => _batchBusy = false);
      }
    } else if (action == 'deleteAll') {
      final ok = await _askConfirm(
        title: '删除所有项目？',
        message: '确定删除全部 ${projects.length} 个项目吗？容器、网络、数据卷和目录都会永久丢失！',
        confirm: '确认永久删除',
      );
      if (ok != true || !mounted) return;
      setState(() => _batchBusy = true);
      try {
        final r = await api.deleteAllProjects();
        if (!mounted) return;
        unawaited(ref.read(projectsProvider.notifier).silentRefresh());
        unawaited(ref.read(overviewProvider.notifier).silentRefresh());
        unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
        AppToast.show(context, '已删除 ${r['deleted'] ?? 0} 个项目');
      } catch (e) {
        if (mounted) AppToast.show(context, '$e');
      } finally {
        if (mounted) setState(() => _batchBusy = false);
      }
    }
  }

  Future<void> _renameProject(ProjectSummary project) async {
    final currentTitle = project.title.isEmpty ? project.name : project.title;
    final existing =
        ref.read(projectsProvider).valueOrNull ?? const <ProjectSummary>[];
    final nextTitle = await showAppInputSheet(
      context,
      title: '重命名项目',
      subtitle: '修改显示名称，不影响服务器目录（${project.name}）与正在运行的容器',
      fieldLabel: '项目名称',
      hintText: '输入新的显示名称',
      initialValue: currentTitle,
      confirmLabel: '保存',
      maxLength: 40,
      icon: AppIcons.edit,
      validator: (v) {
        if (existing.any(
          (p) =>
              p.id != project.id &&
              p.title.trim().toLowerCase() == v.toLowerCase(),
        )) {
          return '已有同名项目「$v」，请更换名称';
        }
        return null;
      },
    );
    if (nextTitle == null || nextTitle == currentTitle || !mounted) return;
    try {
      await ref.read(apiProvider)!.updateProject(project.id, title: nextTitle);
      if (!mounted) return;
      unawaited(ref.read(projectsProvider.notifier).silentRefresh());
      unawaited(ref.read(overviewProvider.notifier).silentRefresh());
      unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
      AppToast.show(context, '已重命名为「$nextTitle」');
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    }
  }

  /// 改项目环境：底部抽屉里选开发 / 测试 / 生产。
  Future<void> _changeEnv(ProjectSummary project) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _EnvSheet(project: project),
    );
    if (picked == null || picked == project.env) return;
    try {
      await ref.read(apiProvider)!.updateProject(project.id, env: picked);
      if (!mounted) return;
      unawaited(ref.read(projectsProvider.notifier).silentRefresh());
      AppToast.show(context, '已移到${envLabel(picked)}环境');
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsProvider);
    final projects = projectsAsync.valueOrNull ?? const <ProjectSummary>[];
    final env = _tab == 0 ? null : _envs[_tab - 1];
    final shown = env == null
        ? projects
        : projects.where((p) => p.env == env).toList();
    final running = projects.where((p) => p.total > 0 && p.running == p.total);

    return TabPage(
      title: '项目',
      subtitle: projects.isEmpty
          ? '还没有项目，点右上角新建一个'
          : '${projects.length} 个项目 · ${running.length} 个全部运行中',
      actions: [
        if (projects.isNotEmpty)
          IconButton(
            tooltip: '批量操作',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onPressed: _batchBusy ? null : () => _openBatchMenu(projects),
            icon: const AppIcon(
              AppIcons.more,
              color: AppColors.ink,
              size: 21,
            ),
          ),
        IconButton(
          tooltip: '应用商店',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AppStorePage()),
          ),
          icon: const AppIcon(
            AppIcons.rocket,
            color: AppColors.ink,
            size: 21,
          ),
        ),
        IconButton(
          tooltip: '新建项目',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          onPressed: _create,
          icon: const AppIcon(
            AppIcons.addCircle,
            color: AppColors.accent,
            size: 24,
          ),
        ),
      ],
      onRefresh: () => ref.read(projectsProvider.notifier).silentRefresh(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UnderlineTabs(
            labels: _tabs,
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 14),
          if (projectsAsync.hasError && !projectsAsync.hasValue)
            StateHint(
              message: '${projectsAsync.error}',
              onRetry: () => ref.refresh(projectsProvider.future),
            )
          else if (!projectsAsync.hasValue && projectsAsync.isLoading)
            const SkeletonProjectCards()
          else if (shown.isEmpty)
            StateHint(
              message: env == null
                  ? '还没有项目，点右上角新建一个'
                  : '${envLabel(env)}环境还没有项目',
            )
          else
            for (var i = 0; i < shown.length; i++) ...[
              _ProjectCard(
                project: shown[i],
                onTap: () {
                  final p = shown[i];
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProjectPage(
                        id: p.id,
                        title: p.title.isEmpty ? p.name : p.title,
                        initialJob: p.job,
                      ),
                    ),
                  );
                },
                onEnvTap: () => _changeEnv(shown[i]),
                onMoreTap: () => _openProjectSheet(shown[i]),
              ),
              if (i != shown.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

/// 环境配色：开发蓝、测试琥珀、生产绿，图标与标签同一色调。
({Color fill, Color ink, AppIconData icon}) _envStyle(String env) =>
    switch (env) {
      'test' => (
        fill: AppColors.warnFill,
        ink: AppColors.warnInk,
        icon: AppIcons.test,
      ),
      'prod' => (
        fill: AppColors.okFill,
        ink: AppColors.okInk,
        icon: AppIcons.rocket,
      ),
      _ => (
        fill: AppColors.infoFill,
        ink: AppColors.infoInk,
        icon: AppIcons.code,
      ),
    };

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.onTap,
    required this.onEnvTap,
    required this.onMoreTap,
  });

  final ProjectSummary project;
  final VoidCallback onTap;
  final VoidCallback onEnvTap;
  final VoidCallback onMoreTap;

  @override
  Widget build(BuildContext context) {
    final style = _envStyle(project.env);
    final total = project.total;
    final phase = project.effectivePhase;
    final status = project.effectiveStatusText;
    final statusColor = project.isBusyPhase
        ? AppColors.infoInk
        : phase == 'running'
        ? AppColors.okInk
        : project.isErrorPhase
        ? AppColors.dangerInk
        : project.isDegradedPhase
        ? AppColors.warnInk
        : AppColors.inkMuted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x0D000000)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A2B241B),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: style.fill,
                borderRadius: BorderRadius.circular(15),
              ),
              child: AppIcon(style.icon, size: 22, color: style.ink),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.title.isEmpty ? project.name : project.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Text(
                        '$total 个应用',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const Text(
                        ' · ',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (project.statusReason.isNotEmpty &&
                      (project.isErrorPhase || project.isDegradedPhase)) ...[
                    const SizedBox(height: 3),
                    Text(
                      project.statusReason,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: project.isErrorPhase
                            ? AppColors.dangerInk
                            : AppColors.warnInk,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            GestureDetector(
              onTap: onEnvTap,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: style.fill,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  envLabel(project.env),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: style.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onMoreTap,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: AppIcon(
                  AppIcons.more,
                  color: AppColors.inkMuted,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _grabber() => Center(
  child: Container(
    width: 36,
    height: 4,
    decoration: BoxDecoration(
      color: AppColors.line,
      borderRadius: BorderRadius.circular(2),
    ),
  ),
);

/// 切换项目环境。
class _EnvSheet extends StatelessWidget {
  const _EnvSheet({required this.project});

  final ProjectSummary project;

  @override
  Widget build(BuildContext context) {
    final name = project.title.isEmpty ? project.name : project.title;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _grabber(),
            const SizedBox(height: 16),
            const Text(
              '移到哪个环境',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$name · 只改分组，不动服务器上的文件',
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            for (final env in const ['dev', 'test', 'prod']) ...[
              _EnvRow(
                env: env,
                selected: project.env == env,
                onTap: () => Navigator.of(context).pop(env),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _EnvRow extends StatelessWidget {
  const _EnvRow({
    required this.env,
    required this.selected,
    required this.onTap,
  });

  final String env;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _envStyle(env);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? style.fill : AppColors.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? style.ink.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            AppIcon(style.icon, size: 20, color: style.ink),
            const SizedBox(width: 10),
            Text(
              '${envLabel(env)}环境',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const Spacer(),
            if (selected)
              AppIcon(AppIcons.checkCircle, size: 20, color: style.ink),
          ],
        ),
      ),
    );
  }
}

class _SheetActionTile extends StatelessWidget {
  const _SheetActionTile({
    required this.icon,
    required this.label,
    required this.hint,
    required this.onTap,
    this.enabled = true,
    this.danger = false,
  });

  final AppIconData icon;
  final String label;
  final String hint;
  final VoidCallback onTap;
  final bool enabled;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final iconColor = !enabled
        ? AppColors.inkFaint
        : danger
            ? AppColors.dangerInk
            : AppColors.accent;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              AppIcon(icon, size: 19, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: danger && enabled ? AppColors.dangerInk : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      hint,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const AppIcon(
                AppIcons.chevronRight,
                size: 13,
                color: AppColors.inkFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}