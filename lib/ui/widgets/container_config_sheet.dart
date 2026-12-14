import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_toast.dart';

/// 容器配置里能改的两块：环境变量、挂载目录。
enum ContainerConfigKind { env, binds }

/// 容器的「环境变量 / 挂载目录」编辑面板。
///
/// 这两项 Docker 不支持热改，保存时后端会按原配置重建容器（名字、端口、
/// 网络别名都保留），所以标题下面先把这句话摆出来，让人知道会中断几秒。
class ContainerConfigSheet extends ConsumerStatefulWidget {
  const ContainerConfigSheet({
    super.key,
    required this.id,
    required this.name,
    required this.kind,
    this.env = const [],
    this.binds = const [],
  });

  final String id;
  final String name;
  final ContainerConfigKind kind;
  final List<Map<String, String>> env;
  final List<String> binds;

  @override
  ConsumerState<ContainerConfigSheet> createState() =>
      _ContainerConfigSheetState();
}

class _EnvDraft {
  _EnvDraft(String key, String value)
    : keyCtrl = TextEditingController(text: key),
      valueCtrl = TextEditingController(text: value);

  final TextEditingController keyCtrl;
  final TextEditingController valueCtrl;

  void dispose() {
    keyCtrl.dispose();
    valueCtrl.dispose();
  }
}

class _ContainerConfigSheetState extends ConsumerState<ContainerConfigSheet> {
  final List<_EnvDraft> _env = [];
  final List<TextEditingController> _binds = [];
  bool _saving = false;

  bool get _isEnv => widget.kind == ContainerConfigKind.env;

  @override
  void initState() {
    super.initState();
    if (_isEnv) {
      for (final row in widget.env) {
        _env.add(_EnvDraft(row['key'] ?? '', row['value'] ?? ''));
      }
    } else {
      for (final b in widget.binds) {
        _binds.add(TextEditingController(text: b));
      }
    }
  }

  @override
  void dispose() {
    for (final e in _env) {
      e.dispose();
    }
    for (final c in _binds) {
      c.dispose();
    }
    super.dispose();
  }

  void _add() {
    setState(() {
      if (_isEnv) {
        _env.add(_EnvDraft('', ''));
      } else {
        _binds.add(TextEditingController(text: ''));
      }
    });
  }

  void _removeAt(int index) {
    setState(() {
      if (_isEnv) {
        _env.removeAt(index).dispose();
      } else {
        _binds.removeAt(index).dispose();
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_isEnv) {
      final seen = <String>{};
      for (final row in _env) {
        final key = row.keyCtrl.text.trim();
        if (key.isEmpty) continue;
        if (seen.contains(key)) {
          AppToast.show(context, '变量名「$key」重复了');
          return;
        }
        seen.add(key);
      }
    }
    setState(() => _saving = true);
    try {
      if (_isEnv) {
        await ref
            .read(apiProvider)!
            .updateContainerConfig(
              widget.id,
              env: [
                for (final row in _env)
                  if (row.keyCtrl.text.trim().isNotEmpty)
                    {'key': row.keyCtrl.text.trim(), 'value': row.valueCtrl.text},
              ],
            );
      } else {
        await ref
            .read(apiProvider)!
            .updateContainerConfig(
              widget.id,
              binds: [
                for (final c in _binds)
                  if (c.text.trim().isNotEmpty) c.text.trim(),
              ],
            );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEnv ? '环境变量' : '挂载目录';
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (ctx, controller) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$title · ${widget.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isEnv
                            ? '保存后按原配置重建容器，服务会中断几秒'
                            : '一行一条，写成 宿主机目录:容器目录，只读加 :ro',
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  icon: const AppIcon(AppIcons.close, size: 20),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              children: [
                if (_isEnv)
                  for (var i = 0; i < _env.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _EnvRow(
                        draft: _env[i],
                        onRemove: _saving ? null : () => _removeAt(i),
                      ),
                    )
                else
                  for (var i = 0; i < _binds.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _BindRow(
                        controller: _binds[i],
                        onRemove: _saving ? null : () => _removeAt(i),
                      ),
                    ),
                if ((_isEnv && _env.isEmpty) || (!_isEnv && _binds.isEmpty))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      _isEnv
                          ? '还没有环境变量，点下面「添加一条」开始。'
                          : '没有挂载目录，点下面「添加一条」开始。',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkFaint,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: _saving ? null : _add,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.line),
                        color: AppColors.glassSoft,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIcon(
                            AppIcons.add,
                            size: 13,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _isEnv ? '添加一条' : '添加挂载',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              8,
              18,
              MediaQuery.paddingOf(context).bottom + 14,
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _saving ? null : () => Navigator.of(context).pop(),
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: AppColors.glassSoft,
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: _saving ? null : _save,
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: _saving
                            ? AppColors.accent.withValues(alpha: 0.6)
                            : AppColors.accent,
                      ),
                      child: Text(
                        _saving ? '正在重建…' : '保存并重建',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EnvRow extends StatelessWidget {
  const _EnvRow({required this.draft, required this.onRemove});

  final _EnvDraft draft;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: TextField(
              controller: draft.keyCtrl,
              style: const TextStyle(
                fontSize: 12.5,
                fontFamily: 'monospace',
                color: AppColors.ink,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.only(right: 6, top: 12, bottom: 12),
                hintText: '变量名',
              ),
            ),
          ),
          const SizedBox(
            width: 14,
            child: Text(
              '=',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.inkFaint),
            ),
          ),
          Expanded(
            flex: 6,
            child: TextField(
              controller: draft.valueCtrl,
              style: const TextStyle(
                fontSize: 12.5,
                fontFamily: 'monospace',
                color: AppColors.ink,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                hintText: '值',
              ),
            ),
          ),
          IconButton(
            onPressed: onRemove,
            visualDensity: VisualDensity.compact,
            icon: const AppIcon(AppIcons.close, size: 15, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}

class _BindRow extends StatelessWidget {
  const _BindRow({required this.controller, required this.onRemove});

  final TextEditingController controller;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(
                fontSize: 12,
                fontFamily: 'monospace',
                color: AppColors.ink,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
                hintText: '/宿主机目录:/容器目录',
              ),
            ),
          ),
          IconButton(
            onPressed: onRemove,
            visualDensity: VisualDensity.compact,
            icon: const AppIcon(AppIcons.close, size: 15, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}