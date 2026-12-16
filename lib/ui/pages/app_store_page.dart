import 'dart:math';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/skeletons.dart';
import 'project_page.dart';
import 'system_page.dart';

/// 应用商店：内置常用开源应用与数据库 Compose 模板，手机上选模板填参数即可一键部署。
class AppStorePage extends ConsumerStatefulWidget {
  const AppStorePage({super.key});

  @override
  ConsumerState<AppStorePage> createState() => _AppStorePageState();
}

class _AppStorePageState extends ConsumerState<AppStorePage> {
  List<String> _categories = const [];
  List<StoreAppTemplate> _items = const [];
  bool _panelUnsupported = false;
  bool _loading = true;
  String? _error;
  String _category = '全部';
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = ref.read(apiProvider);
    if (api == null) {
      setState(() {
        _loading = false;
        _error = '请先连接一台服务器';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await api.storeApps();
      if (!mounted) return;
      setState(() {
        _categories = res.categories;
        _items = res.items;
        _panelUnsupported = res.panelUnsupported;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  List<StoreAppTemplate> get _filtered {
    final q = _search.text.trim().toLowerCase();
    return _items
        .where((a) => _category == '全部' || a.category == _category)
        .where((a) {
          if (q.isEmpty) return true;
          return a.name.toLowerCase().includes(q) ||
              a.id.toLowerCase().includes(q) ||
              a.tagline.toLowerCase().includes(q) ||
              a.tags.any((t) => t.toLowerCase().includes(q));
        })
        .toList();
  }

  Future<void> _openInstall(StoreAppTemplate app) async {
    if (_panelUnsupported) {
      final goUpgrade = await showAppConfirmDialog(
        context,
        title: '面板版本过旧',
        message:
            '当前服务器上的 Hostbox 面板版本还不支持「应用商店」接口。请先升级到 0.1.1 或更高版本。',
        cancelLabel: '知道了',
        confirmLabel: '去检查更新',
        icon: AppIcons.download,
        tone: AppDialogTone.info,
      );
      if (goUpgrade == true && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SystemPage()),
        );
      }
      return;
    }

    final created = await showModalBottomSheet<({ProjectSummary project, Job? job})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _InstallAppSheet(app: app, ref: ref),
    );
    if (created == null || !mounted) return;
    unawaited(ref.read(projectsProvider.notifier).silentRefresh());
    unawaited(ref.read(overviewProvider.notifier).silentRefresh());
    unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
    final p = created.project;
    AppToast.show(
      context,
      created.job != null ? '已创建「${p.title}」，正在部署…' : '已创建「${p.title}」',
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectPage(
          id: p.id,
          title: p.title.isEmpty ? p.name : p.title,
          initialJob: created.job,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = ['全部', ..._categories];
    final shown = _filtered;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: TabPage(
        showBack: true,
        title: '应用商店',
        subtitle: _items.isEmpty ? '精选容器编排模板' : '内置 ${_items.length} 款模板，填端口即可部署',
        onRefresh: _load,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_panelUnsupported) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warnFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const AppIcon(
                      AppIcons.info,
                      size: 18,
                      color: AppColors.warnInk,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        '当前服务器面板版本较旧，仅可浏览模板；升级到 0.1.1+ 后可一键安装。',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: AppColors.warnInk,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SystemPage(),
                        ),
                      ),
                      child: const Text('去升级'),
                    ),
                  ],
                ),
              ),
            ],
            Container(
              decoration: BoxDecoration(
                color: AppColors.glass,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x8CFFFFFF)),
              ),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
                decoration: const InputDecoration(
                  hintText: '搜索模板，如 WordPress / MySQL / Redis…',
                  hintStyle: TextStyle(fontSize: 13, color: AppColors.inkFaint),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.inkMuted,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            if (cats.length > 1) ...[
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedPills<String>(
                  value: cats.contains(_category) ? _category : '全部',
                  options: [for (final c in cats) PillOption(c, c)],
                  onChanged: (c) => setState(() => _category = c),
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (_error != null)
              StateHint(message: _error!, onRetry: _load)
            else if (_loading && _items.isEmpty)
              const SkeletonProjectCards()
            else if (shown.isEmpty)
              const StateHint(message: '没有找到匹配的应用模板')
            else
              for (var i = 0; i < shown.length; i++) ...[
                _StoreAppCard(
                  app: shown[i],
                  onInstall: () => _openInstall(shown[i]),
                ),
                if (i != shown.length - 1) const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

extension on String {
  bool includes(String needle) => contains(needle);
}

Color _parseHexColor(String hex) {
  final clean = hex.replaceFirst('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return AppColors.accent;
}

class _StoreAppCard extends StatelessWidget {
  const _StoreAppCard({required this.app, required this.onInstall});

  final StoreAppTemplate app;
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context) {
    final badgeColor = _parseHexColor(app.color);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _AppIconBadge(
                icon: app.icon,
                iconUrl: app.iconUrl,
                color: badgeColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          app.name,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            app.version,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${app.category} · ${app.installs} 次安装',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.inkFaint,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: onInstall,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accentSoft,
                  foregroundColor: AppColors.accent,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: const Text(
                  '安装',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            app.tagline,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppColors.inkMuted,
            ),
          ),
          if (app.tags.isNotEmpty) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in app.tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      t,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InstallAppSheet extends StatefulWidget {
  const _InstallAppSheet({required this.app, required this.ref});

  final StoreAppTemplate app;
  final WidgetRef ref;

  @override
  State<_InstallAppSheet> createState() => _InstallAppSheetState();
}

class _InstallAppSheetState extends State<_InstallAppSheet> {
  late final TextEditingController _projectName;
  late final TextEditingController _title;
  late final Map<String, TextEditingController> _paramCtrls;
  late String _version;
  String _env = 'prod';
  bool _toExisting = false;
  int? _targetProjectId;
  bool _pinned = false;
  late final Map<String, String> _compVersions;
  final Map<String, bool> _pinnedComps = {};
  bool _deploy = true;
  bool _showYaml = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _version = widget.app.versions.isNotEmpty
        ? widget.app.versions.first.version
        : widget.app.version;
    final existing =
        widget.ref.read(projectsProvider).valueOrNull ?? const <ProjectSummary>[];
    if (existing.isNotEmpty) {
      _targetProjectId = existing.first.id;
    } else {
      unawaited(widget.ref.read(projectsProvider.notifier).silentRefresh());
    }
    final suffix = 100 + Random().nextInt(900);
    _projectName = TextEditingController(text: '${widget.app.id}-$suffix');
    final usedTitles = {
      for (final p in existing) p.title.trim().toLowerCase(),
    };
    _title = TextEditingController(
      text: usedTitles.contains(widget.app.name.toLowerCase())
          ? '${widget.app.name}-$suffix'
          : widget.app.name,
    );
    _compVersions = {
      for (final c in widget.app.components)
        c.key: c.defaultVersion.isNotEmpty
            ? c.defaultVersion
            : (c.versions.isNotEmpty ? c.versions.first : ''),
    };
    _paramCtrls = {
      for (final p in _activeParams)
        p.key: TextEditingController(text: p.defaultValue),
    };
  }

  StoreAppVersion? get _selectedVersionMeta =>
      widget.app.versions.where((v) => v.version == _version).firstOrNull;

  List<StoreAppParam> get _activeParams {
    final v = _selectedVersionMeta;
    if (v != null && v.params.isNotEmpty) return v.params;
    return widget.app.params;
  }

  String get _activeCompose {
    final v = _selectedVersionMeta;
    if (v != null && v.compose.isNotEmpty) return v.compose;
    return widget.app.compose;
  }

  @override
  void dispose() {
    _projectName.dispose();
    _title.dispose();
    for (final c in _paramCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  String get _renderedYaml {
    var out = _activeCompose;
    for (final p in _activeParams) {
      final val = (_paramCtrls[p.key]?.text ?? p.defaultValue)
          .replaceAll('\r', '')
          .replaceAll('\n', '');
      out = out.replaceAll('{{${p.key}}}', val);
    }
    for (final c in widget.app.components) {
      final cv = _compVersions[c.key] ?? c.defaultVersion;
      if (cv.isEmpty) continue;
      out = out.replaceAll('{{comp_${c.key}_version}}', cv);
      if (c.imageRepo.isNotEmpty) {
        final escaped = RegExp.escape(c.imageRepo);
        out = out.replaceFirst(
          RegExp('(image:\\s*$escaped:)[^\\s"\']+'),
          '\$1$cv',
        );
      }
    }
    return out;
  }

  Future<void> _install() async {
    final existing =
        widget.ref.read(projectsProvider).valueOrNull ?? const <ProjectSummary>[];
    final name = _projectName.text.trim().toLowerCase();
    final title = _title.text.trim().isEmpty
        ? widget.app.name
        : _title.text.trim();
    if (!_toExisting) {
      if (!RegExp(r'^[a-z][a-z0-9-]{1,38}$').hasMatch(name)) {
        setState(() => _error = '项目标识需 2–39 位小写字母、数字和连字符，以字母开头');
        return;
      }
      if (existing.any((p) => p.name.toLowerCase() == name)) {
        setState(() => _error = '项目标识「$name」已存在');
        return;
      }
      if (existing.any(
        (p) => p.title.trim().toLowerCase() == title.toLowerCase(),
      )) {
        setState(() => _error = '已有同名项目「$title」，请更换显示名称');
        return;
      }
    } else if (_targetProjectId == null || _targetProjectId! <= 0) {
      setState(() => _error = '请选择要部署到的已有项目');
      return;
    }
    for (final p in _activeParams) {
      if (p.required && (_paramCtrls[p.key]?.text.trim() ?? '').isEmpty) {
        setState(() => _error = '请填写「${p.label}」');
        return;
      }
    }
    final api = widget.ref.read(apiProvider);
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await api.installStoreApp(
        templateId: widget.app.id,
        version: _version,
        targetProjectId: _toExisting ? _targetProjectId : null,
        projectName: _toExisting ? '' : name,
        title: _toExisting ? '' : title,
        env: _env,
        params: {
          for (final e in _paramCtrls.entries) e.key: e.value.text.trim(),
        },
        deploy: _deploy,
        pinned: _pinned,
        componentVersions: _compVersions,
        pinnedComponents: {
          for (final e in _pinnedComps.entries)
            if (e.value) e.key: true,
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop(res);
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
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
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
              const SizedBox(height: 16),
              Text(
                '安装 ${widget.app.name}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.app.description.isEmpty
                    ? widget.app.tagline
                    : widget.app.description,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.inkMuted,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.dangerFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.dangerInk,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Builder(
                builder: (context) {
                  final existing =
                      widget.ref.watch(projectsProvider).valueOrNull ??
                      const <ProjectSummary>[];
                  final selectedTargetId = existing.any((p) => p.id == _targetProjectId)
                      ? _targetProjectId
                      : existing.firstOrNull?.id;
                  final curName = _projectName.text.trim().toLowerCase();
                  final curTitle = _title.text.trim().isEmpty
                      ? widget.app.name
                      : _title.text.trim();
                  final dupName = !_toExisting &&
                      curName.isNotEmpty &&
                      existing.any((p) => p.name.toLowerCase() == curName);
                  final dupTitle = !_toExisting &&
                      curTitle.isNotEmpty &&
                      existing.any(
                        (p) =>
                            p.title.trim().toLowerCase() ==
                            curTitle.toLowerCase(),
                      );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '部署目标',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SegmentedPills<String>(
                        value: _toExisting ? 'existing' : 'new',
                        options: [
                          const PillOption('new', '新建项目'),
                          PillOption(
                            'existing',
                            '已有项目 (${existing.length})',
                          ),
                        ],
                        onChanged: (v) {
                          if (v == 'existing' && existing.isEmpty) {
                            setState(() => _error = '当前还没有可用项目，请先新建项目');
                            return;
                          }
                          setState(() {
                            _toExisting = v == 'existing';
                            if (_toExisting &&
                                _targetProjectId == null &&
                                existing.isNotEmpty) {
                              _targetProjectId = existing.first.id;
                            }
                            _error = null;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      if (_toExisting) ...[
                        DropdownButtonFormField<int>(
                          initialValue: selectedTargetId,
                          decoration: InputDecoration(
                            labelText: '选择目标项目',
                            labelStyle: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.inkMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.canvas,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: [
                            for (final p in existing)
                              DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  '${p.title.isEmpty ? p.name : p.title} (${p.name})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(() => _targetProjectId = v),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '将合并服务与存储卷到目标项目；若有同名服务会拦截提示。',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Expanded(
                              child: _boxField(
                                controller: _projectName,
                                label: '项目标识',
                                hint: '例如 wp-blog',
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _boxField(
                                controller: _title,
                                label: '显示名称',
                                hint: widget.app.name,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                        if (dupName || dupTitle) ...[
                          const SizedBox(height: 6),
                          Text(
                            dupName
                                ? '项目标识「$curName」已存在，请更换标识'
                                : '已有同名项目「$curTitle」，请更换显示名称',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.dangerInk,
                            ),
                          ),
                        ],
                      ],
                    ],
                  );
                },
              ),
              if (widget.app.components.isNotEmpty) ...[
                const SizedBox(height: 12),
                Builder(
                  builder: (_) {
                    final isMultiComp = widget.app.components.length > 1;
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isMultiComp ? '组件版本与固定' : '版本选择',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              const Text(
                                '固定当前项目',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Switch(
                                value: _pinned,
                                onChanged: (v) => setState(() => _pinned = v),
                              ),
                            ],
                          ),
                          Text(
                            isMultiComp
                                ? '开启后锁定当前项目全部组件，也可单独固定某个组件'
                                : '开启后不再向当前项目推送新版本升级提醒',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          for (var i = 0; i < widget.app.components.length; i++) ...[
                            const SizedBox(height: 10),
                            Builder(
                              builder: (_) {
                                final c = widget.app.components[i];
                                final curV = _compVersions[c.key] ??
                                    (c.versions.isNotEmpty
                                        ? c.versions.first
                                        : c.defaultVersion);
                                final isCompPinned =
                                    _pinned || (_pinnedComps[c.key] == true);
                                return Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        initialValue: c.versions.contains(curV)
                                            ? curV
                                            : c.versions.firstOrNull,
                                        decoration: InputDecoration(
                                          labelText: c.name,
                                          labelStyle: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.inkMuted,
                                          ),
                                          filled: true,
                                          fillColor: AppColors.surface,
                                          isDense: true,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                        items: [
                                          for (
                                            var vi = 0;
                                            vi < c.versions.length;
                                            vi++
                                          )
                                            DropdownMenuItem(
                                              value: c.versions[vi],
                                              child: Text(
                                                'v${c.versions[vi]}${vi == 0 ? ' (最新)' : ''}',
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                        onChanged: (v) {
                                          if (v == null) return;
                                          setState(() {
                                            _compVersions[c.key] = v;
                                            if (i == 0) _version = v;
                                          });
                                        },
                                      ),
                                    ),
                                    if (isMultiComp) ...[
                                      const SizedBox(width: 8),
                                      Column(
                                        children: [
                                          Checkbox(
                                            value: isCompPinned,
                                            onChanged: _pinned
                                                ? null
                                                : (v) => setState(
                                                    () => _pinnedComps[c.key] =
                                                        v == true,
                                                  ),
                                          ),
                                          const Text(
                                            '固定',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.inkMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ] else ...[
                if (widget.app.versions.length > 1) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _version,
                    decoration: InputDecoration(
                      labelText: '选择模板版本',
                      labelStyle: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkMuted,
                      ),
                      filled: true,
                      fillColor: AppColors.canvas,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: [
                      for (final v in widget.app.versions)
                        DropdownMenuItem(
                          value: v.version,
                          child: Text(
                            'v${v.version}${v.notes.isNotEmpty ? ' · ${v.notes}' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _version = v;
                        for (final p in _activeParams) {
                          _paramCtrls.putIfAbsent(
                            p.key,
                            () => TextEditingController(text: p.defaultValue),
                          );
                        }
                      });
                    },
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '固定当前版本号',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              '开启后不再推送该应用的新版本升级提示',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _pinned,
                        onChanged: (v) => setState(() => _pinned = v),
                      ),
                    ],
                  ),
                ),
              ],
              if (!_toExisting) ...[
                const SizedBox(height: 12),
                const Text(
                  '环境',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentedPills<String>(
                  value: _env,
                  options: const [
                    PillOption('dev', '开发'),
                    PillOption('test', '测试'),
                    PillOption('prod', '生产'),
                  ],
                  onChanged: (v) => setState(() => _env = v),
                ),
              ],
              for (final p in _activeParams) ...[
                const SizedBox(height: 12),
                _boxField(
                  controller: _paramCtrls[p.key]!,
                  label: p.required ? '${p.label} *' : p.label,
                  hint: p.hint.isNotEmpty ? p.hint : p.defaultValue,
                  keyboardType: p.type == 'number'
                      ? TextInputType.number
                      : TextInputType.text,
                  onChanged: (_) {
                    if (_showYaml) setState(() {});
                  },
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '创建后立即启动部署',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '关闭则仅创建项目与画布，稍后手动点部署',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _deploy,
                      onChanged: (v) => setState(() => _deploy = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _showYaml = !_showYaml),
                  child: Text(_showYaml ? '收起 compose.yaml' : '预览 compose.yaml'),
                ),
              ),
              if (_showYaml)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    _renderedYaml,
                    style: const TextStyle(
                      fontFamily: 'Menlo',
                      fontSize: 11,
                      height: 1.5,
                      color: AppColors.surface,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy ? null : _install,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _busy
                      ? '正在提交…'
                      : _toExisting
                      ? (_deploy ? '合并并重新部署' : '合并到已有项目')
                      : (_deploy ? '确认安装并部署' : '确认创建项目'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _boxField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    ValueChanged<String>? onChanged,
  }) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    onChanged: onChanged,
    style: const TextStyle(fontSize: 14, color: AppColors.ink),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint),
      filled: true,
      fillColor: AppColors.canvas,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
      ),
    ),
  );
}

class _AppIconBadge extends StatelessWidget {
  const _AppIconBadge({
    required this.icon,
    required this.iconUrl,
    required this.color,
  });

  final String icon;
  final String iconUrl;
  final Color color;

  bool get _canLoadRaster {
    final u = iconUrl.trim().toLowerCase();
    return (u.startsWith('http://') || u.startsWith('https://')) &&
        !u.endsWith('.svg');
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Text(
        icon,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
    if (!_canLoadRaster) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: 44,
        height: 44,
        color: color.withValues(alpha: 0.12),
        child: Image.network(
          iconUrl,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}
