import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/page_scaffold.dart';
import 'project_page.dart';
import '../theme/app_icons.dart';

/// 项目：列出面板上的项目，点进去看画布、部署和日志。
class ProjectsPage extends ConsumerStatefulWidget {
  const ProjectsPage({super.key});

  @override
  ConsumerState<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends ConsumerState<ProjectsPage> {
  Future<void> _create() async {
    final name = TextEditingController();
    final title = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _CreateProjectSheet(name: name, title: title),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider)!.createProject(name.text, title.text);
      if (!mounted) return;
      ref.invalidate(projectsProvider);
      _toast('项目已创建');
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
    return TabPage(
      title: '项目',
      subtitle: '${projects.length} 个项目 · 点进去看画布、部署和日志',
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
          if (projectsAsync.hasError)
            StateHint(
              message: '${projectsAsync.error}',
              onRetry: () => ref.refresh(projectsProvider.future),
            )
          else if (projects.isEmpty)
            const StateHint(message: '还没有项目，点右上角新建一个')
          else
            for (var i = 0; i < projects.length; i++) ...[
              _ProjectCard(
                project: projects[i],
                onTap: () {
                  final p = projects[i];
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProjectPage(
                        id: p.id,
                        title: p.title.isEmpty ? p.name : p.title,
                      ),
                    ),
                  );
                },
              ),
              if (i != projects.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.onTap});

  final ProjectSummary project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final running = project.running;
    final total = project.total;
    final status = total == 0
        ? '未部署'
        : (running == total ? '全部运行中' : '$running / $total 运行中');
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x7AFFFFFF)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: (running > 0 ? AppColors.okInk : AppColors.inkFaint)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AppIcon(
                AppIcons.folder,
                size: 20,
                color: running > 0 ? AppColors.okInk : AppColors.inkMuted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.title.isEmpty ? project.name : project.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${project.name} · $status',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '更新于 ${relativeTime(project.updatedAt)}',
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
            const AppIcon(
              AppIcons.chevronRight,
              color: AppColors.inkFaint,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

/// 新建项目：底部抽屉，与确认抽屉同一套视觉。
class _CreateProjectSheet extends StatelessWidget {
  const _CreateProjectSheet({required this.name, required this.title});

  final TextEditingController name;
  final TextEditingController title;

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
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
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
                '项目标识用于目录和容器命名，创建后不可修改；显示名称随时可改。',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: name,
                autofocus: true,
                style: const TextStyle(fontSize: 15, color: AppColors.ink),
                decoration: _field('项目标识', '英文、小写，例如 my-site'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: title,
                style: const TextStyle(fontSize: 15, color: AppColors.ink),
                decoration: _field('显示名称', '可不填，默认用项目标识'),
                onSubmitted: (_) => _done(context),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(false),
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
    final v = name.text.trim().toLowerCase();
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
    Navigator.of(context).pop(true);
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
