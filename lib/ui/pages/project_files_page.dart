import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_background.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/skeletons.dart';

/// 项目文件：看项目目录里的东西，点开文本文件能直接改。
///
/// 权限跟网页端一致 —— 后端只让访问这个项目的目录，单文件 2MB。
class ProjectFilesPage extends ConsumerStatefulWidget {
  const ProjectFilesPage({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.projectTitle,
  });

  final int projectId;
  final String projectName;
  final String projectTitle;

  @override
  ConsumerState<ProjectFilesPage> createState() => _ProjectFilesPageState();
}

class _ProjectFilesPageState extends ConsumerState<ProjectFilesPage> {
  List<ProjectFile> _items = const [];
  String _path = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  HostboxApi? get _api => ref.read(apiProvider);

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final items = await _api!.projectFiles(widget.projectId, _path);
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) setState(() => _error = '$e');
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  void _enter(String name) {
    setState(() {
      _path = _path.isEmpty ? name : '$_path/$name';
      _items = const [];
    });
    _load();
  }

  void _up() {
    if (_path.isEmpty) return;
    final parts = _path.split('/')..removeLast();
    setState(() {
      _path = parts.join('/');
      _items = const [];
    });
    _load();
  }

  Future<void> _openFile(ProjectFile file) async {
    final full = _path.isEmpty ? file.name : '$_path/${file.name}';
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ProjectFileEditPage(
          projectId: widget.projectId,
          path: full,
          name: file.name,
        ),
      ),
    );
    if (changed == true) await _load(silent: true);
  }

  String get _display =>
      '/projects/${widget.projectName}${_path.isEmpty ? '' : '/$_path'}';

  @override
  Widget build(BuildContext context) {
    return TabPage(
      showBack: true,
      title: '文件',
      subtitle: widget.projectTitle,
      onRefresh: () => _load(silent: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PathBar(
            path: _display,
            canUp: _path.isNotEmpty,
            onUp: _up,
            onRefresh: () => _load(),
          ),
          const SizedBox(height: 12),
          if (_error != null)
            StateHint(message: _error!, onRetry: () => _load())
          else if (_loading && _items.isEmpty)
            const SkeletonRows(count: 6, height: 54)
          else if (_items.isEmpty)
            const StateHint(message: '这个目录是空的')
          else
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0x0D000000)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A2B241B),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _items.length; i++) ...[
                      _FileRow(
                        file: _items[i],
                        onTap: () => _items[i].isDir
                            ? _enter(_items[i].name)
                            : _openFile(_items[i]),
                      ),
                      if (i != _items.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 46,
                          color: Color(0x0F000000),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            '只能访问当前项目目录，单文件上限 2MB；改动保存后立即生效。',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.6,
              color: AppColors.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}

/// 当前目录 + 上一级：长路径用等宽小字，放不下就横向滚动。
class _PathBar extends StatelessWidget {
  const _PathBar({
    required this.path,
    required this.canUp,
    required this.onUp,
    required this.onRefresh,
  });

  final String path;
  final bool canUp;
  final VoidCallback onUp;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.glassSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          if (canUp)
            _PathButton(icon: AppIcons.back, label: '上一级', onTap: onUp),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: canUp ? 4 : 8),
              child: Text(
                path,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontFamily: 'monospace',
                  color: AppColors.inkMuted,
                ),
              ),
            ),
          ),
          _PathButton(icon: AppIcons.refresh, label: '', onTap: onRefresh),
        ],
      ),
    );
  }
}

class _PathButton extends StatelessWidget {
  const _PathButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: label.isEmpty ? 8 : 6,
          vertical: 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: 15, color: AppColors.accent),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 3),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: AppColors.accent),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 一行：目录或文件图标 + 名字 + 右侧（目录给箭头，文件给大小）。
class _FileRow extends StatelessWidget {
  const _FileRow({required this.file, required this.onTap});

  final ProjectFile file;
  final VoidCallback onTap;

  static String _time(DateTime? t) {
    if (t == null) return '';
    final now = DateTime.now();
    final diff = now.difference(t);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inHours < 24) return '${diff.inHours} 小时前';
    if (diff.inDays < 30) return '${diff.inDays} 天前';
    return '${t.year}-${_two(t.month)}-${_two(t.day)}';
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            AppIcon(
              file.isDir ? AppIcons.folder : AppIcons.file,
              size: 17,
              color: file.isDir ? AppColors.warnInk : AppColors.inkMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  if (!file.isDir)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '${formatBytes(file.size)} · ${_time(file.modTime)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.inkFaint,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppIcon(AppIcons.chevronRight, size: 16, color: AppColors.inkFaint),
          ],
        ),
      ),
    );
  }
}

/// 文本文件编辑页：等宽字体铺满，改完右上角保存。
class ProjectFileEditPage extends ConsumerStatefulWidget {
  const ProjectFileEditPage({
    super.key,
    required this.projectId,
    required this.path,
    required this.name,
  });

  final int projectId;
  final String path;
  final String name;

  @override
  ConsumerState<ProjectFileEditPage> createState() =>
      _ProjectFileEditPageState();
}

class _ProjectFileEditPageState extends ConsumerState<ProjectFileEditPage> {
  final _controller = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final content = await ref
          .read(apiProvider)!
          .readProjectFile(widget.projectId, widget.path);
      if (!mounted) return;
      setState(() {
        _controller.text = content;
        _dirty = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(apiProvider)!
          .writeProjectFile(widget.projectId, widget.path, _controller.text);
      if (!mounted) return;
      setState(() => _dirty = false);
      AppToast.show(context, '已保存 ${widget.name}');
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const AppIcon(AppIcons.back, color: AppColors.ink),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            widget.path,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontFamily: 'monospace',
                              color: AppColors.inkFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_saving)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Text(
                          '保存中…',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: '保存',
                      onPressed: !_dirty || _saving ? null : _save,
                      icon: AppIcon(
                        AppIcons.save,
                        size: 21,
                        color: _dirty ? AppColors.accent : AppColors.inkFaint,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: SkeletonLogLines(lines: 10),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: _load, child: const Text('重试')),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x0D000000)),
        ),
        child: TextField(
          controller: _controller,
          expands: true,
          maxLines: null,
          minLines: null,
          textAlignVertical: TextAlignVertical.top,
          keyboardType: TextInputType.multiline,
          onChanged: (_) {
            if (!_dirty) setState(() => _dirty = true);
          },
          style: const TextStyle(
            fontSize: 12,
            height: 1.6,
            fontFamily: 'monospace',
            color: AppColors.ink,
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            isCollapsed: true,
            hintText: '空文件',
          ),
        ),
      ),
    );
  }
}
