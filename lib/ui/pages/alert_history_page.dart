import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/skeletons.dart';

/// 超阈回看：把落库的分钟级采样按连续超阈合并成时段。
///
/// 实时告警只在跨线那一刻响一次，事后想复盘"昨天三点内存到过多少"，
/// 就在这里按 24 小时 / 7 天 / 30 天翻。
class AlertHistoryPage extends ConsumerStatefulWidget {
  const AlertHistoryPage({super.key});

  @override
  ConsumerState<AlertHistoryPage> createState() => _AlertHistoryPageState();
}

class _AlertHistoryPageState extends ConsumerState<AlertHistoryPage> {
  static const _ranges = <PillOption<String>>[
    PillOption('24h', '24 小时'),
    PillOption('7d', '7 天'),
    PillOption('30d', '30 天'),
  ];

  String _range = '24h';
  List<AlertWindow> _items = const [];
  int _samples = 0;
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
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final r = await ref.read(apiProvider)!.alertHistory(_range);
      if (!mounted || seq != _seq) return;
      setState(() {
        _items = r.items;
        _samples = r.samples;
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
      _items = const [];
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final ongoing = _items.where((e) => e.ongoing).length;
    return TabPage(
      showBack: true,
      title: '超阈回看',
      subtitle: _loading && _items.isEmpty
          ? '正在扫描采样…'
          : _items.isEmpty
          ? '这段时间没有超过告警线'
          : '${_items.length} 段${ongoing > 0 ? ' · $ongoing 段还在超阈' : ''}',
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
          else if (_loading && _items.isEmpty)
            const SkeletonRows(count: 3, height: 70, icon: false)
          else if (_items.isEmpty)
            StateHint(
              message: _samples > 0
                  ? '这段区间里没有超过告警线的时段（共 $_samples 个采样点）'
                  : '采样还在积累，过几分钟再看',
            )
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
                      _WindowRow(item: _items[i]),
                      if (i != _items.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 16,
                          color: Color(0x0F000000),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            '按现在的告警线扫描每分钟的采样点，连续超阈的合成一段，中间断两分钟以内不拆。'
            '采样从这一版才开始落库（保留 30 天），更早的区间是空的。',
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

class _WindowRow extends StatelessWidget {
  const _WindowRow({required this.item});

  final AlertWindow item;

  static String _hm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// 起点带「今天 / 昨天 / 月-日」，同一天时终点只留时分。
  static String _span(int from, int to) {
    final a = DateTime.fromMillisecondsSinceEpoch(from * 1000);
    final b = DateTime.fromMillisecondsSinceEpoch(to * 1000);
    String day(DateTime t) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final that = DateTime(t.year, t.month, t.day);
      final diff = today.difference(that).inDays;
      if (diff == 0) return '今天';
      if (diff == 1) return '昨天';
      return '${t.month}-${t.day.toString().padLeft(2, '0')}';
    }

    final same = a.year == b.year && a.month == b.month && a.day == b.day;
    return same
        ? '${day(a)} ${_hm(a)} – ${_hm(b)}'
        : '${day(a)} ${_hm(a)} – ${day(b)} ${_hm(b)}';
  }

  @override
  Widget build(BuildContext context) {
    final name = item.label.replaceAll('使用率', '').trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name.isEmpty ? item.metric : name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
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
                        color: item.ongoing
                            ? AppColors.dangerFill
                            : AppColors.curtain,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.ongoing ? '仍在超阈' : '${item.minutes} 分钟',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: item.ongoing
                              ? AppColors.dangerInk
                              : AppColors.inkMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _span(item.from, item.to),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.inkMuted,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.peak.toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: item.ongoing
                      ? AppColors.dangerInk
                      : AppColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '线 ${item.threshold.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppColors.inkFaint,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}