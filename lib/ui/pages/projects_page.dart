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
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('新建项目'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '项目标识（英文、小写）',
                hintText: 'my-site',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: title,
              decoration: const InputDecoration(labelText: '显示名称（可不填）'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('创建'),
          ),
        ],
      ),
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
