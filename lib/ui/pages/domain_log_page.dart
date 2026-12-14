import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/skeletons.dart';

/// 一个域名的访问情况：区间汇总 + 最近 5 分钟的原始请求。
///
/// 汇总来自按分钟聚合的库表（保留 30 天），原始请求只在内存里留最新 60 条，
/// 所以上面的数字能回看，下面的明细是"刚刚发生了什么"。
class DomainLogPage extends ConsumerStatefulWidget {
  const DomainLogPage({super.key, required this.host});

  final String host;

  @override
  ConsumerState<DomainLogPage> createState() => _DomainLogPageState();
}

class _DomainLogPageState extends ConsumerState<DomainLogPage> {
  static const _ranges = <PillOption<String>>[
    PillOption('24h', '24 小时'),
    PillOption('7d', '7 天'),
  ];

  String _range = '24h';
  HostTraffic? _stat;
  List<AccessLine> _lines = const [];
  bool _loading = true;
  String? _error;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    final seq = ++_seq;
    if (!silent) setState(() => _loading = true);
    try {
      final r = await ref.read(apiProvider)!.domainTraffic(_range);
      if (!mounted || seq != _seq) return;
      final mine = r.items.where((e) => e.host == widget.host);
      setState(() {
        _stat = mine.isEmpty ? null : mine.first;
        _lines = r.recent.where((e) => e.host == widget.host).toList();
        _error = null;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted && seq == _seq) setState(() => _loading = false);
    }
  }

  void _switch(String range) {
    if (range == _range) return;
    setState(() {
      _range = range;
      _stat = null;
      _lines = const [];
    });
    _load();
  }

  static String _size(int n) {
    if (n >= 1 << 30) return '${(n / (1 << 30)).toStringAsFixed(1)} GB';
    if (n >= 1 << 20) return '${(n / (1 << 20)).toStringAsFixed(1)} MB';
    if (n >= 1 << 10) return '${(n / (1 << 10)).toStringAsFixed(0)} KB';
    return '$n B';
  }

  static String _clock(int t) {
    final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final stat = _stat;
    return TabPage(
      showBack: true,
      title: '访问日志',
      subtitle: widget.host,
      onRefresh: () => _load(silent: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedPills<String>(
            value: _range,
            options: _ranges,
            onChanged: _switch,
          ),
          const SizedBox(height: 14),
          if (_error != null)
            StateHint(message: _error!, onRetry: () => _load())
          else if (_loading && stat == null)
            const SkeletonRows(count: 2, height: 84, icon: false)
          else if (stat == null || stat.hits == 0)
            const StateHint(message: '这段时间还没有请求')
          else
            _Summary(stat: stat),
          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                '最近请求',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '最近 5 分钟 · 最多 60 条',
                style: TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_lines.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  '最近 5 分钟没有请求',
                  style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _lines.length; i++) ...[
                    _LineRow(line: _lines[i], clock: _clock(_lines[i].t)),
                    if (i != _lines.length - 1)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        indent: 14,
                        color: Color(0x0F000000),
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.stat});

  final HostTraffic stat;

  @override
  Widget build(BuildContext context) {
    final errs = stat.errors;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${stat.hits}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: AppColors.ink,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '次请求',
                  style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                ),
              ),
              const Spacer(),
              if (errs > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dangerFill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    stat.err5 > 0 ? '${stat.err5} 个 5xx' : '$errs 个错误',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dangerInk,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Mini(label: '平均耗时', value: '${stat.avgMs}ms'),
              const SizedBox(width: 10),
              _Mini(label: '流量', value: _DomainLogPageState._size(stat.bytes)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: AppColors.inkFaint),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({required this.line, required this.clock});

  final AccessLine line;
  final String clock;

  Color get _tone {
    if (line.status >= 500) return AppColors.dangerInk;
    if (line.status >= 400) return AppColors.warnInk;
    if (line.status >= 300) return AppColors.inkMuted;
    return AppColors.okInk;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          Text(
            clock,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.inkFaint,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 30,
            child: Text(
              '${line.status}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _tone,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              line.method,
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
            ),
          ),
          Expanded(
            child: Text(
              line.uri,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${line.ms}ms',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.inkFaint,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}