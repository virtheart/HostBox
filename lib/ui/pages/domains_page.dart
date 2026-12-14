import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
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
      setState(() => _items = items);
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
      if (mounted && !silent) setState(() => _loading = false);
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('解除域名绑定？'),
        content: Text('${d.host} 将不再转发到「${d.projectTitle}」的 ${d.service}。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.dangerInk),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('解除绑定'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider)!.deleteDomain(d.id);
      if (!mounted) return;
      _toast('${d.host} 已解除绑定');
      await _load();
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
    ref.listen(apiProvider, (prev, next) {
      if (prev != next) _load();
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
        actions: [],
        onRefresh: _load,
        child: _error != null
            ? StateHint(message: _error!, onRetry: _load)
            : _loading && _items.isEmpty
            ? const SkeletonRows(count: 4)
            : _items.isEmpty
            ? const StateHint(message: '还没有绑定域名。到项目画布里添加域名节点，就能用 HTTPS 访问应用。')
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
