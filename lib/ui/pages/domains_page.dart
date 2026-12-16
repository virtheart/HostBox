import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/app_toast.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/skeletons.dart';
import '../theme/app_icons.dart';
import 'domain_log_page.dart';

/// 域名：列出已经绑定的域名，能直接打开网站或解除绑定。
class DomainsPage extends ConsumerStatefulWidget {
  const DomainsPage({super.key});

  @override
  ConsumerState<DomainsPage> createState() => _DomainsPageState();
}

class _DomainsPageState extends ConsumerState<DomainsPage> {
  List<DomainInfo> _items = [];
  Map<String, HostTraffic> _traffic = const {};
  bool _loading = true;
  bool _loaded = false;
  bool _inFlight = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (_inFlight) return;
    _inFlight = true;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final api = ref.read(apiProvider);
      if (api == null) return;
      final items = await api.domains();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loaded = true;
      });
      // 访问量单独拉一次，失败不影响域名列表本身
      try {
        final t = await api.domainTraffic('24h');
        if (!mounted) return;
        setState(() {
          _traffic = {for (final x in t.items) x.host: x};
        });
      } catch (_) {}
    } catch (e) {
      if (mounted && !silent) setState(() => _error = '$e');
    } finally {
      _inFlight = false;
      if (mounted) {
        setState(() {
          _loaded = true;
          if (!silent) _loading = false;
        });
      }
    }
  }

  Future<void> _open(DomainInfo d) async {
    final uri = Uri.parse(d.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      _toast('打不开 ${d.url}');
    }
  }

  void _openLog(DomainInfo d) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DomainLogPage(host: d.host)),
    );
  }

  Future<void> _delete(DomainInfo d) async {
    final ok = await showAppConfirmDialog(
      context,
      title: '解除域名绑定？',
      message: '${d.host} 将不再转发到「${d.projectTitle}」的 ${d.service}。',
      confirmLabel: '解除绑定',
      icon: AppIcons.linkOff,
      tone: AppDialogTone.danger,
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider)!.deleteDomain(d.id);
      if (!mounted) return;
      unawaited(ref.read(overviewProvider.notifier).silentRefresh());
      unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
      _toast('${d.host} 已解除绑定');
      await _load(silent: true);
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  Future<void> _openBind() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _BindDomainSheet(api: api, ref: ref),
    );
    if (added == true && mounted) {
      AppToast.show(context, '域名已绑定，正在申请证书');
      await _load();
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    AppToast.show(context, message);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(apiProvider, (prev, next) {
      if (prev != next) {
        setState(() => _loaded = false);
        _load();
      }
    });
    ref.listen(heartbeatProvider, (prev, next) {
      if (prev != next) _load(silent: true);
    });
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: TabPage(
        showBack: true,
        title: '域名',
        subtitle: _items.isEmpty ? '还没有绑定域名' : '共 ${_items.length} 个域名',
        actions: [
          IconButton(
            tooltip: '绑定域名',
            onPressed: _openBind,
            icon: const AppIcon(
              AppIcons.addCircle,
              color: AppColors.accent,
              size: 24,
            ),
          ),
        ],
        onRefresh: () => _load(silent: true),
        child: _error != null
            ? StateHint(message: _error!, onRetry: _load)
            : _loading && !_loaded
            ? const SkeletonRows(count: 4)
            : _items.isEmpty
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.glass,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x8CFFFFFF)),
                ),
                child: Column(
                  children: [
                    const Text(
                      '还没有绑定域名',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '把域名绑定到项目应用端口上，内置 Caddy 会自动申请 HTTPS 证书。',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.55,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _openBind,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('绑定第一个域名'),
                    ),
                  ],
                ),
              )
            : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final d = _items[i];
                    return _DomainCard(
                      d: d,
                      traffic: _traffic[d.host],
                      onOpen: () => _open(d),
                      onLog: () => _openLog(d),
                      onDelete: () => _delete(d),
                    );
                  },
                ),
      ),
    );
  }
}

class _DomainCard extends StatelessWidget {
  const _DomainCard({
    required this.d,
    required this.traffic,
    required this.onOpen,
    required this.onLog,
    required this.onDelete,
  });

  final DomainInfo d;
  final HostTraffic? traffic;
  final VoidCallback onOpen;
  final VoidCallback onLog;
  final VoidCallback onDelete;

  static String _size(int n) {
    if (n >= 1 << 30) return '${(n / (1 << 30)).toStringAsFixed(1)} GB';
    if (n >= 1 << 20) return '${(n / (1 << 20)).toStringAsFixed(1)} MB';
    if (n >= 1 << 10) return '${(n / (1 << 10)).toStringAsFixed(0)} KB';
    return '$n B';
  }

  @override
  Widget build(BuildContext context) {
    final running = d.running;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onOpen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppIcon(
                        AppIcons.globe,
                        size: 18,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          d.host,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '→ ${d.projectTitle} · ${d.service}:${d.port}',
                    style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _Pill(
                        text: running ? '运行中' : '未启动',
                        color: running ? AppColors.okInk : AppColors.inkMuted,
                      ),
                      const SizedBox(width: 8),
                      _Pill(
                        text: d.cert == 'issued'
                            ? '证书 ${d.expiresInDays} 天'
                            : '证书签发中',
                        color: d.cert == 'issued'
                            ? AppColors.okInk
                            : AppColors.warnInk,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text(
                        '近 24 小时',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        traffic == null || traffic!.hits == 0
                            ? '暂无请求'
                            : '${traffic!.hits} 次 · ${traffic!.avgMs}ms · ${_size(traffic!.bytes)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.inkMuted,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (traffic != null && traffic!.errors > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${traffic!.errors} 错',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dangerInk,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                      const Spacer(),
                      GestureDetector(
                        onTap: onLog,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Row(
                            children: const [
                              Text(
                                '日志',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accent,
                                ),
                              ),
                              AppIcon(
                                AppIcons.chevronRight,
                                size: 13,
                                color: AppColors.accent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: '解除绑定',
            onPressed: onDelete,
            icon: AppIcon(
              AppIcons.linkOff,
              size: 20,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BindDomainSheet extends StatefulWidget {
  const _BindDomainSheet({required this.api, required this.ref});

  final HostboxApi api;
  final WidgetRef ref;

  @override
  State<_BindDomainSheet> createState() => _BindDomainSheetState();
}

class _BindDomainSheetState extends State<_BindDomainSheet> {
  final _host = TextEditingController();
  final _service = TextEditingController();
  final _port = TextEditingController(text: '80');

  List<ProjectSummary> _projects = const [];
  ProjectSummary? _selectedProject;
  List<({String service, int port})> _appTargets = const [];
  bool _loadingProjects = true;
  bool _busy = false;
  bool _needForce = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    _host.dispose();
    _service.dispose();
    _port.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    try {
      final list = await widget.api.projects();
      if (!mounted) return;
      setState(() {
        _projects = list;
        _loadingProjects = false;
      });
      if (list.isNotEmpty) {
        await _selectProject(list.first);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingProjects = false;
        _error = '$e';
      });
    }
  }

  Future<void> _selectProject(ProjectSummary p) async {
    setState(() {
      _selectedProject = p;
      _appTargets = const [];
    });
    try {
      final detail = await widget.api.project(p.id);
      if (!mounted) return;
      final targets = <({String service, int port})>[];
      for (final n in detail.nodes) {
        if (n.type != 'app') continue;
        if (n.data.ports.isNotEmpty) {
          for (final gp in n.data.ports) {
            if (gp.private > 0) {
              targets.add((service: n.data.name, port: gp.private));
            }
          }
        } else {
          targets.add((service: n.data.name, port: 80));
        }
      }
      setState(() {
        _appTargets = targets;
        if (targets.isNotEmpty) {
          _service.text = targets.first.service;
          _port.text = '${targets.first.port}';
        } else if (detail.services.isNotEmpty) {
          _service.text = detail.services.first.name;
        }
      });
    } catch (_) {}
  }

  Future<void> _submit({bool force = false}) async {
    final p = _selectedProject;
    if (p == null) {
      setState(() => _error = '请先创建一个项目并添加服务');
      return;
    }
    final host = _host.text.trim();
    final service = _service.text.trim();
    final port = int.tryParse(_port.text.trim()) ?? 0;
    if (host.isEmpty || service.isEmpty || port < 1 || port > 65535) {
      setState(() => _error = '请填写完整域名、服务名和 1–65535 端口');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      if (!force) _needForce = false;
    });
    try {
      final res = await widget.api.createDomain(
        host: host,
        projectId: p.id,
        service: service,
        port: port,
        force: force,
      );
      if (!mounted) return;
      if (res.needForce) {
        setState(() {
          _busy = false;
          _needForce = true;
          _error =
              '${res.message ?? '域名尚未解析到本机'}${res.serverIp != null && res.serverIp!.isNotEmpty ? '（服务器 IP：${res.serverIp}）' : ''}';
        });
        return;
      }
      unawaited(widget.ref.read(overviewProvider.notifier).silentRefresh());
      unawaited(widget.ref.read(notificationsProvider.notifier).silentRefresh());
      Navigator.of(context).pop(true);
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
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
              const Text(
                '绑定域名',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                '选择项目和应用服务端口，保存后自动配置 Caddy HTTPS 证书。',
                style: TextStyle(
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
                    color: _needForce
                        ? AppColors.warnFill
                        : AppColors.dangerFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: _needForce
                          ? AppColors.warnInk
                          : AppColors.dangerInk,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _host,
                autofocus: true,
                keyboardType: TextInputType.url,
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
                decoration: _input('域名', '例如 app.example.com'),
              ),
              const SizedBox(height: 12),
              if (_loadingProjects)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              else if (_projects.isEmpty)
                const Text(
                  '还没有项目，请先创建或从应用商店部署一个项目。',
                  style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                )
              else ...[
                const Text(
                  '选择项目',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in _projects)
                      ChoiceChip(
                        label: Text(p.title.isEmpty ? p.name : p.title),
                        selected: _selectedProject?.id == p.id,
                        onSelected: (_) => _selectProject(p),
                      ),
                  ],
                ),
                if (_appTargets.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    '快捷选择服务端口',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in _appTargets)
                        ActionChip(
                          label: Text('${t.service}:${t.port}'),
                          onPressed: () => setState(() {
                            _service.text = t.service;
                            _port.text = '${t.port}';
                          }),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _service,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                        decoration: _input('服务名', '例如 wordpress'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _port,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                        decoration: _input('容器端口', '80'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              if (_needForce)
                FilledButton(
                  onPressed: _busy ? null : () => _submit(force: true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.warnInk,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: Text(_busy ? '绑定中…' : '解析还没生效，仍然绑定'),
                )
              else
                FilledButton(
                  onPressed: _busy || _projects.isEmpty
                      ? null
                      : () => _submit(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: Text(_busy ? '正在绑定…' : '确认绑定'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _input(String label, String hint) => InputDecoration(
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
  );
}
