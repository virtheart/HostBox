import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/skeletons.dart';
import '../widgets/underline_tabs.dart';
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

  Future<void> _create() async {
    final name = TextEditingController();
    final title = TextEditingController();
    final result = await showModalBottomSheet<(String, String)?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _CreateProjectSheet(name: name, title: title),
    );
    if (result == null) return;
    try {
      await ref
          .read(apiProvider)!
          .createProject(name.text.trim(), title.text.trim(), env: result.$2);
      if (!mounted) return;
      ref.invalidate(projectsProvider);
      _toast('项目已创建');
    } catch (e) {
      if (mounted) _toast('$e');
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
      ref.invalidate(projectsProvider);
      _toast('已移到${envLabel(picked)}环境');
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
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
        IconButton(
          tooltip: '新建项目',
          onPressed: _create,
          icon: const AppIcon(
            AppIcons.addCircle,
            color: AppColors.accent,
            size: 24,
          ),
        ),
      ],
      onRefresh: () => ref.refresh(projectsProvider.future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UnderlineTabs(
            labels: _tabs,
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 14),
          if (projectsAsync.hasError)
            StateHint(
              message: '${projectsAsync.error}',
              onRetry: () => ref.refresh(projectsProvider.future),
            )
          else if (projectsAsync.isLoading && projects.isEmpty)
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
                      builder: (_) =>
                          ProjectPage(id: p.id, title: p.title.isEmpty ? p.name : p.title),
                    ),
                  );
                },
                onEnvTap: () => _changeEnv(shown[i]),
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
  });

  final ProjectSummary project;
  final VoidCallback onTap;
  final VoidCallback onEnvTap;

  @override
  Widget build(BuildContext context) {
    final style = _envStyle(project.env);
    final total = project.total;
    final allRunning = total > 0 && project.running == total;
    final status = total == 0
        ? '未部署'
        : (allRunning ? '运行中' : '${project.running}/$total 运行中');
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
                      Text(
                        status,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: allRunning
                              ? AppColors.okInk
                              : AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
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
            const SizedBox(width: 6),
            const AppIcon(
              AppIcons.chevronRight,
              color: AppColors.inkFaint,
              size: 18,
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

/// 新建项目：底部抽屉，与确认抽屉同一套视觉；环境决定它落在哪个 Tab。
class _CreateProjectSheet extends StatefulWidget {
  const _CreateProjectSheet({required this.name, required this.title});

  final TextEditingController name;
  final TextEditingController title;

  @override
  State<_CreateProjectSheet> createState() => _CreateProjectSheetState();
}

class _CreateProjectSheetState extends State<_CreateProjectSheet> {
  String _env = 'dev';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _grabber(),
              const SizedBox(height: 18),
              const Text(
                '新建项目',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '项目标识用于目录和容器命名，创建后不可修改；显示名称和环境随时可改。',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: widget.name,
                autofocus: true,
                style: const TextStyle(fontSize: 15, color: AppColors.ink),
                decoration: _field('项目标识', '英文、小写，例如 my-site'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: widget.title,
                style: const TextStyle(fontSize: 15, color: AppColors.ink),
                decoration: _field('显示名称', '可不填，默认用项目标识'),
                onSubmitted: (_) => _done(context),
              ),
              const SizedBox(height: 16),
              const Text(
                '环境',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final env in const ['dev', 'test', 'prod']) ...[
                    Expanded(
                      child: _EnvChip(
                        env: env,
                        selected: _env == env,
                        onTap: () => setState(() => _env = env),
                      ),
                    ),
                    if (env != 'prod') const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.canvas,
                        foregroundColor: AppColors.ink,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _done(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.onAccent,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '创建项目',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _done(BuildContext context) {
    final v = widget.name.text.trim().toLowerCase();
    if (v.isEmpty || !RegExp(r'^[a-z0-9][a-z0-9-]*$').hasMatch(v)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('项目标识只能用小写英文、数字和 -，并以字母或数字开头'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    Navigator.of(context).pop((v, _env));
  }

  InputDecoration _field(String label, String hint) => InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
    hintStyle: const TextStyle(fontSize: 13, color: AppColors.inkFaint),
    filled: true,
    fillColor: AppColors.canvas,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
    ),
  );
}

class _EnvChip extends StatelessWidget {
  const _EnvChip({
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
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? style.fill : AppColors.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? style.ink.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
        child: Text(
          envLabel(env),
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? style.ink : AppColors.inkMuted,
          ),
        ),
      ),
    );
  }
}