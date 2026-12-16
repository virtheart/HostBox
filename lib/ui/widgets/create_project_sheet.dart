import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../pages/project_page.dart';
import '../theme/app_colors.dart';
import 'app_toast.dart';

/// 原地弹出「新建项目」抽屉；创建成功后立即刷新并直接进入该项目详情页。
Future<ProjectSummary?> showCreateProjectSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final api = ref.read(apiProvider);
  if (api == null) {
    AppToast.show(context, '请先连接一台服务器');
    return null;
  }
  final created = await showModalBottomSheet<ProjectSummary>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.ink.withValues(alpha: 0.45),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _CreateProjectSheet(ref: ref),
  );
  if (created == null || !context.mounted) return null;
  unawaited(ref.read(projectsProvider.notifier).silentRefresh());
  unawaited(ref.read(overviewProvider.notifier).silentRefresh());
  unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
  AppToast.show(context, '项目已创建');
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ProjectPage(
        id: created.id,
        title: created.title.isEmpty ? created.name : created.title,
      ),
    ),
  );
  return created;
}

class _CreateProjectSheet extends StatefulWidget {
  const _CreateProjectSheet({required this.ref});

  final WidgetRef ref;

  @override
  State<_CreateProjectSheet> createState() => _CreateProjectSheetState();
}

class _CreateProjectSheetState extends State<_CreateProjectSheet> {
  final _name = TextEditingController();
  final _title = TextEditingController();
  String _env = 'dev';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final v = _name.text.trim().toLowerCase();
    if (v.isEmpty || !RegExp(r'^[a-z][a-z0-9-]{1,38}$').hasMatch(v)) {
      setState(() {
        _error = '项目标识需 2–39 位，只用小写英文、数字和 -，且以字母开头';
      });
      return;
    }
    final existing =
        widget.ref.read(projectsProvider).valueOrNull ?? const <ProjectSummary>[];
    final targetTitle = _title.text.trim().isEmpty ? v : _title.text.trim();
    if (existing.any((p) => p.name.toLowerCase() == v)) {
      setState(() => _error = '已经有一个叫「$v」的项目标识了');
      return;
    }
    if (existing.any(
      (p) => p.title.trim().toLowerCase() == targetTitle.toLowerCase(),
    )) {
      setState(() => _error = '已经有一个叫「$targetTitle」的项目了，请换一个名称');
      return;
    }
    final api = widget.ref.read(apiProvider);
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final created = await api.createProject(
        v,
        targetTitle,
        env: _env,
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing =
        widget.ref.watch(projectsProvider).valueOrNull ?? const <ProjectSummary>[];
    final curName = _name.text.trim().toLowerCase();
    final curTitle = _title.text.trim().isEmpty ? curName : _title.text.trim();
    final dupName = curName.isNotEmpty &&
        existing.any((p) => p.name.toLowerCase() == curName);
    final dupTitle = curTitle.isNotEmpty &&
        existing.any(
          (p) => p.title.trim().toLowerCase() == curTitle.toLowerCase(),
        );
    final dupWarning = dupName
        ? '项目标识「$curName」已存在'
        : dupTitle
        ? '已有同名项目「$curTitle」，请更换显示名称'
        : null;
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
                '项目标识用于目录和容器命名，创建后不可修改；显示名称和环境随时可改。',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.inkMuted,
                ),
              ),
              if (_error != null || dupWarning != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.dangerFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error ?? dupWarning!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.dangerInk,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                autofocus: true,
                onChanged: (_) => setState(() => _error = null),
                style: const TextStyle(fontSize: 15, color: AppColors.ink),
                decoration: _field('项目标识', '英文、小写，例如 my-site'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _title,
                onChanged: (_) => setState(() => _error = null),
                style: const TextStyle(fontSize: 15, color: AppColors.ink),
                decoration: _field('显示名称', '可不填，默认用项目标识'),
                onSubmitted: (_) => _busy || dupWarning != null ? null : _submit(),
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
                      onPressed: _busy ? null : () => Navigator.of(context).pop(),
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
                      onPressed: (_busy || dupWarning != null) ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.onAccent,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _busy ? '创建中…' : '创建并进入',
                        style: const TextStyle(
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
    final (fill, ink) = switch (env) {
      'test' => (AppColors.warnFill, AppColors.warnInk),
      'prod' => (AppColors.okFill, AppColors.okInk),
      _ => (AppColors.infoFill, AppColors.infoInk),
    };
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? fill : AppColors.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? ink.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
        child: Text(
          envLabel(env),
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? ink : AppColors.inkMuted,
          ),
        ),
      ),
    );
  }
}
