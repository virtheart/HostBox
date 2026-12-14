import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/skeletons.dart';

/// 监控：主机 CPU / 内存 / 磁盘 / 网络 / 磁盘 IO / 负载，以及每个容器的占用。
/// 数据来自 `/monitor/series`，采样间隔由后端决定（最短 5 秒）。
class MonitorPage extends ConsumerStatefulWidget {
  const MonitorPage({super.key});

  @override
  ConsumerState<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends ConsumerState<MonitorPage> {
  /// `--dart-define=HB_MONITOR_RANGE=30d` 时直接打开某个区间，方便截图核对。
  static const _startRange = String.fromEnvironment('HB_MONITOR_RANGE');

  MonitorSeries? _series;
  String _range = _startRange.isEmpty ? '1h' : _startRange;
  bool _loading = true;
  bool _inFlight = false;
  bool _exporting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// [silent] 为 true 时是心跳刷新：保留旧曲线，拿到新数据直接替换。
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
      final series = await api.monitor(range: _range);
      if (!mounted) return;
      setState(() {
        _series = series;
        _error = null;
      });
    } catch (e) {
      if (mounted && !silent) setState(() => _error = '$e');
    } finally {
      _inFlight = false;
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  /// 导出当前区间的 CSV：存到临时目录，再交给系统分享面板。
  Future<void> _export() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final api = ref.read(apiProvider);
      if (api == null) return;
      final bytes = await api.exportMetrics(_range);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/hostbox-metrics-$_range.csv');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'HostBox 监控 ${_rangeLabel(_range)}',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('导出失败：$e'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(apiProvider, (prev, next) {
      if (prev != next) _load();
    });
    ref.listen(heartbeatProvider, (prev, next) {
      if (prev != next) _load(silent: true);
    });

    final host = _series?.host ?? const <SeriesPoint>[];
    final last = host.isEmpty ? null : host.last;
    final step = _series?.step ?? 5;

    return TabPage(
      title: '监控',
      subtitle: _rangeLabel(_range),
      actions: [
        GestureDetector(
          onTap: _export,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Opacity(
                  opacity: _exporting ? 0.45 : 1,
                  child: AppIcon(
                    AppIcons.download,
                    size: 14,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  _exporting ? '导出中…' : '导出',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _exporting ? AppColors.inkMuted : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedPills<String>(
            value: _range,
            options: const [
              PillOption('1h', '1时'),
              PillOption('3h', '3时'),
              PillOption('24h', '24时'),
              PillOption('7d', '7天'),
              PillOption('30d', '30天'),
            ],
            onChanged: (range) {
              setState(() => _range = range);
              _load();
            },
          ),
          const SizedBox(height: 12),
          if (_error != null)
            StateHint(message: _error!, onRetry: _load)
          else if (_loading && _series == null)
            const SkeletonMonitor()
          else ...[
            _MetricGrid(host: host, last: last),
            const SizedBox(height: 12),
            _ChartCard(
              title: '网络流量',
              series: [
                _ChartSeries(
                  label: '上行',
                  color: AppColors.accent,
                  values: [for (final p in host) p.netTx],
                ),
                _ChartSeries(
                  label: '下行',
                  color: AppColors.infoInk,
                  values: [for (final p in host) p.netRx],
                ),
              ],
              times: [for (final p in host) p.t],
              trailing: last == null
                  ? null
                  : '↑ ${formatRate(last.netTx)}  ↓ ${formatRate(last.netRx)}',
              formatY: formatRate,
            ),
            const SizedBox(height: 10),
            _ChartCard(
              title: '磁盘 IO',
              series: [
                _ChartSeries(
                  label: '读',
                  color: AppColors.okInk,
                  values: [for (final p in host) p.diskRead],
                ),
                _ChartSeries(
                  label: '写',
                  color: AppColors.warnInk,
                  values: [for (final p in host) p.diskWrite],
                ),
              ],
              times: [for (final p in host) p.t],
              trailing: last == null
                  ? null
                  : '读 ${formatRate(last.diskRead)} · 写 ${formatRate(last.diskWrite)}',
              formatY: formatRate,
            ),
            const SizedBox(height: 10),
            _LoadCard(last: last, host: host),
            const SizedBox(height: 10),
            _AlertCard(last: last),
            const SizedBox(height: 10),
            _ContainerUsage(
              series: _series,
              longRange: _range == '7d' || _range == '30d',
            ),
            const SizedBox(height: 8),
            Text(
              '每 ${_stepText(step)} 一个点，共 ${host.length} 个点',
              style: const TextStyle(fontSize: 10, color: AppColors.inkFaint),
            ),
          ],
        ],
      ),
    );
  }
}

String _rangeLabel(String range) => switch (range) {
  '3h' => '最近 3 小时',
  '24h' => '最近 24 小时',
  '7d' => '最近 7 天',
  '30d' => '最近 30 天',
  _ => '最近 1 小时',
};

String _stepText(int step) {
  if (step < 60) return '$step 秒';
  if (step < 3600) return '${step ~/ 60} 分钟';
  return '${step ~/ 3600} 小时';
}

double _avg(List<double> values) =>
    values.isEmpty ? 0 : values.reduce((a, b) => a + b) / values.length;

double _peak(List<double> values) =>
    values.isEmpty ? 0 : values.reduce(math.max);

/// 四块大数字：CPU / 内存 / 磁盘 / 网络。当前值用大字，和均值比出涨跌。
class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.host, required this.last});

  final List<SeriesPoint> host;
  final SeriesPoint? last;

  @override
  Widget build(BuildContext context) {
    final cpu = [for (final p in host) p.cpu];
    final mem = [for (final p in host) p.mem];
    final disk = [for (final p in host) p.disk];
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'CPU',
                value: last?.cpu ?? 0,
                delta: (last?.cpu ?? 0) - _avg(cpu),
                sub: '峰值 ${formatPercent(_peak(cpu))}',
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: '内存',
                value: last?.mem ?? 0,
                delta: (last?.mem ?? 0) - _avg(mem),
                sub: '峰值 ${formatPercent(_peak(mem))}',
                color: AppColors.infoInk,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: '磁盘',
                value: last?.disk ?? 0,
                delta: (last?.disk ?? 0) - _avg(disk),
                sub: '峰值 ${formatPercent(_peak(disk))}',
                color: AppColors.warnInk,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _NetCard(last: last)),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.delta,
    required this.sub,
    required this.color,
  });

  final String label;
  final double value;

  /// 当前值和区间均值之差，用来显示涨跌箭头。
  final double delta;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // 85% 以上算危险，70% 以上算偏高，数字跟着变色。
    final ink = value >= 0.85
        ? AppColors.dangerInk
        : value >= 0.7
        ? AppColors.warnInk
        : AppColors.ink;
    return _Tile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatPercent1(value),
                style: TextStyle(
                  fontSize: 24,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(width: 5),
              if (delta.abs() >= 0.005)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: AppIcon(
                    delta > 0 ? AppIcons.arrowUp : AppIcons.arrowDown,
                    size: 11,
                    color: delta > 0 ? AppColors.warnInk : AppColors.okInk,
                  ),
                ),
              if (delta.abs() >= 0.005)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '${(delta.abs() * 100).toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: delta > 0 ? AppColors.warnInk : AppColors.okInk,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}

/// 网络卡：上行和下行分两行，箭头跟着颜色走。
class _NetCard extends StatelessWidget {
  const _NetCard({required this.last});

  final SeriesPoint? last;

  @override
  Widget build(BuildContext context) {
    return _Tile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              AppIcon(AppIcons.chart, size: 11, color: AppColors.accent),
              SizedBox(width: 6),
              Text(
                '网络',
                style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const AppIcon(
                AppIcons.arrowUp,
                size: 12,
                color: AppColors.accent,
              ),
              const SizedBox(width: 4),
              Text(
                formatRate(last?.netTx),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const AppIcon(
                AppIcons.arrowDown,
                size: 12,
                color: AppColors.infoInk,
              ),
              const SizedBox(width: 4),
              Text(
                formatRate(last?.netRx),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x7AFFFFFF)),
      ),
      child: child,
    );
  }
}

/// 一张曲线卡：标题 + 当前值 + 多色曲线 + 图例。
class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.series,
    required this.times,
    required this.formatY,
    this.trailing,
  });

  final String title;
  final List<_ChartSeries> series;
  final List<int> times;
  final String Function(double) formatY;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x7AFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (trailing != null)
                Text(
                  trailing!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.inkMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(
              painter: _LinePainter(
                times: times,
                series: series,
                formatY: formatY,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final s in series) ...[
                _Legend(color: s.color, label: s.label),
                const SizedBox(width: 14),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// 系统负载：三个平均值 + 一条 1 分钟负载曲线。
class _LoadCard extends StatelessWidget {
  const _LoadCard({required this.last, required this.host});

  final SeriesPoint? last;
  final List<SeriesPoint> host;

  @override
  Widget build(BuildContext context) {
    final values = [for (final p in host) p.load1];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x7AFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '系统负载',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _LoadCell(label: '1 分钟', value: last?.load1 ?? 0),
              const SizedBox(width: 24),
              _LoadCell(label: '5 分钟', value: last?.load5 ?? 0),
              const SizedBox(width: 24),
              _LoadCell(label: '15 分钟', value: last?.load15 ?? 0),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '持续高于 CPU 核数，说明任务在排队',
            style: TextStyle(fontSize: 9.5, color: AppColors.inkFaint),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 90,
            width: double.infinity,
            child: CustomPaint(
              painter: _LinePainter(
                times: [for (final p in host) p.t],
                series: [
                  _ChartSeries(
                    label: '1 分钟',
                    color: AppColors.accent,
                    values: values,
                  ),
                ],
                formatY: (v) => v.toStringAsFixed(1),
                showTime: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadCell extends StatelessWidget {
  const _LoadCell({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value.toStringAsFixed(2),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 9.5, color: AppColors.inkFaint),
        ),
      ],
    );
  }
}

/// 告警：按当前采样判断，超过 85% 才提出来。
class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.last});

  final SeriesPoint? last;

  @override
  Widget build(BuildContext context) {
    final alerts = <(String, double)>[
      if ((last?.cpu ?? 0) >= 0.85) ('CPU 使用率', last!.cpu),
      if ((last?.mem ?? 0) >= 0.85) ('内存使用率', last!.mem),
      if ((last?.disk ?? 0) >= 0.85) ('磁盘使用率', last!.disk),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: alerts.isEmpty ? AppColors.glass : AppColors.dangerFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: alerts.isEmpty ? const Color(0x7AFFFFFF) : AppColors.dangerInk,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(
                alerts.isEmpty ? AppIcons.checkCircle : AppIcons.monitor,
                size: 13,
                color: alerts.isEmpty ? AppColors.okInk : AppColors.dangerInk,
              ),
              const SizedBox(width: 6),
              const Text(
                '告警信息',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              const Text(
                '阈值 85%',
                style: TextStyle(fontSize: 9.5, color: AppColors.inkFaint),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (alerts.isEmpty)
            const Text(
              '各项指标都在阈值以内，运行正常。',
              style: TextStyle(fontSize: 11, color: AppColors.inkMuted),
            )
          else
            for (final (name, value) in alerts)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '$name ${formatPercent(value)}，已超过 85%',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.dangerInk,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// 每个容器的占用：CPU / 内存 / 网络。
class _ContainerUsage extends StatelessWidget {
  const _ContainerUsage({required this.series, required this.longRange});

  final MonitorSeries? series;

  /// 7 天 / 30 天读的是落库的历史，只有主机指标，没有容器明细。
  final bool longRange;

  @override
  Widget build(BuildContext context) {
    final entries = (series?.containers.entries ?? const []).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x7AFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '容器',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                entries.isEmpty ? '' : '${entries.length} 个',
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppColors.inkFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            Text(
              longRange
                  ? '7 天和 30 天只保留主机指标；看容器占用切到 24 小时以内。'
                  : '还没有容器数据。部署项目后这里会显示每个容器的占用。',
              style: const TextStyle(fontSize: 11, color: AppColors.inkMuted),
            )
          else
            for (final e in entries) ...[
              Builder(
                builder: (context) {
                  final last = e.value.isEmpty ? null : e.value.last;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                e.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            Text(
                              'CPU ${formatPercent(last?.cpu ?? 0)} · 内存 ${formatPercent(last?.mem ?? 0)}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '↑ ${formatRate(last?.netTx)} · ↓ ${formatRate(last?.netRx)}',
                          style: const TextStyle(
                            fontSize: 9,
                            color: AppColors.inkFaint,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 34,
                          child: CustomPaint(
                            painter: _LinePainter(
                              times: [for (final p in e.value) p.t],
                              series: [
                                _ChartSeries(
                                  label: 'CPU',
                                  color: AppColors.accent,
                                  values: [for (final p in e.value) p.cpu],
                                ),
                              ],
                              formatY: formatPercent,
                              maxY: 1,
                              showTime: false,
                              compact: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
        ),
      ],
    );
  }
}

class _ChartSeries {
  const _ChartSeries({
    required this.label,
    required this.color,
    required this.values,
  });

  final String label;
  final Color color;
  final List<double> values;
}

/// 多条曲线的折线图。纵轴随数据挑刻度，百分比图固定 0 / 50 / 100 三档。
class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.times,
    required this.series,
    required this.formatY,
    this.maxY,
    this.showTime = true,
    this.compact = false,
  });

  final List<int> times;
  final List<_ChartSeries> series;
  final String Function(double) formatY;

  /// 纵轴上限。百分比图传 1，刻度就是 0 / 50 / 100。
  final double? maxY;
  final bool showTime;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final left = compact ? 2.0 : 36.0;
    final bottom = showTime ? 16.0 : 2.0;
    final plot = Rect.fromLTRB(left, 6, size.width - 2, size.height - bottom);
    if (plot.width <= 0 || plot.height <= 0 || times.length < 2) return;

    var maxV = 0.0;
    for (final s in series) {
      for (final v in s.values) {
        if (v.isFinite && v > maxV) maxV = v;
      }
    }
    final isPercent = maxY != null;
    final ceiling = maxY ?? _niceMax(maxV);

    final grid = Paint()
      ..color = const Color(0x14000000)
      ..strokeWidth = 1;
    final divisions = isPercent ? 2 : 4;
    for (var i = 0; i <= divisions; i++) {
      final y = plot.top + plot.height * i / divisions;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      if (!compact) {
        _label(
          canvas,
          formatY(ceiling * (1 - i / divisions)),
          Offset(0, y - 5),
          fontSize: 8,
        );
      }
    }

    void drawSeries(_ChartSeries s) {
      if (s.values.length < 2) return;
      final minT = times.first;
      final maxT = times.last;
      final span = math.max(1, maxT - minT);
      final path = Path();
      for (var i = 0; i < s.values.length && i < times.length; i++) {
        final v = s.values[i].isFinite ? s.values[i] : 0.0;
        final x = plot.left + (times[i] - minT) / span * plot.width;
        final y = plot.bottom - (v / ceiling).clamp(0.0, 1.0) * plot.height;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = compact ? 1.4 : 1.8
          ..color = s.color
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (final s in series) {
      drawSeries(s);
    }

    if (showTime) {
      final start = DateTime.fromMillisecondsSinceEpoch(times.first * 1000);
      final end = DateTime.fromMillisecondsSinceEpoch(times.last * 1000);
      _label(canvas, _hhmm(start), Offset(plot.left, plot.bottom + 3));
      final endText = _hhmm(end);
      _label(
        canvas,
        endText,
        Offset(plot.right - endText.length * 4.2, plot.bottom + 3),
      );
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset offset, {
    double fontSize = 8,
    Color color = AppColors.inkFaint,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: fontSize, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) =>
      old.times.length != times.length ||
      old.series.length != series.length ||
      (times.isNotEmpty && old.times.last != times.last);

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

/// 给纵轴挑一个整齐的最大值：1 / 2 / 5 × 10^n。
double _niceMax(double peak) {
  if (peak <= 0) return 1;
  final exp = (math.log(peak) / math.ln10).floor();
  final base = math.pow(10, exp).toDouble();
  final n = peak / base;
  final mult = n <= 1
      ? 1.0
      : n <= 2
      ? 2.0
      : n <= 5
      ? 5.0
      : 10.0;
  return mult * base;
}
