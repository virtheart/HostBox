import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/page_scaffold.dart';

/// 监控：主机 CPU / 内存曲线，可选时间范围，数据来自 `/monitor/series`。
class MonitorPage extends ConsumerStatefulWidget {
  const MonitorPage({super.key});

  @override
  ConsumerState<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends ConsumerState<MonitorPage> {
  MonitorSeries? _series;
  String _range = '3h';
  bool _loading = true;
  bool _inFlight = false;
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

  @override
  Widget build(BuildContext context) {
    ref.listen(apiProvider, (prev, next) {
      if (prev != next) _load();
    });
    ref.listen(heartbeatProvider, (prev, next) {
      if (prev != next) _load(silent: true);
    });
    final overview = ref.watch(overviewProvider).valueOrNull;
    final usage = overview?.usage;
    return TabPage(
      title: '监控',
      subtitle: _rangeLabel(_range),
      actions: [
        SegmentedButton<String>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            selectedBackgroundColor: AppColors.accent,
            selectedForegroundColor: Colors.white,
          ),
          segments: const [
            ButtonSegment(value: '1h', label: Text('1时')),
            ButtonSegment(value: '3h', label: Text('3时')),
            ButtonSegment(value: '24h', label: Text('24时')),
          ],
          selected: {_range},
          onSelectionChanged: (set) {
            setState(() => _range = set.first);
            _load();
          },
        ),
      ],
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'CPU',
                  value: formatPercent(usage?.cpu ?? 0),
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: '内存',
                  value: formatPercent(usage?.mem ?? 0),
                  sub: usage == null
                      ? null
                      : '${formatBytes(usage.memUsed)} / ${formatBytes(usage.memTotal)}',
                  color: AppColors.infoInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: '磁盘',
                  value: formatPercent(usage?.disk ?? 0),
                  sub: usage == null
                      ? null
                      : '${formatBytes(usage.diskUsed)} / ${formatBytes(usage.diskTotal)}',
                  color: AppColors.warnInk,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: '运行时长',
                  value: formatUptime(overview?.server.uptime ?? 0),
                  color: AppColors.okInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_error != null)
            StateHint(message: _error!, onRetry: _load)
          else if (_loading && _series == null)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_series == null || _series!.host.isEmpty)
            const StateHint(message: '还没有采样数据，稍等一分钟再刷新')
          else
            _Chart(series: _series!),
          const SizedBox(height: 10),
          if (_series != null && _series!.host.isNotEmpty)
            Text(
              '每 30 秒采样一次，显示 ${_series!.host.length} 个点',
              style: const TextStyle(fontSize: 10, color: AppColors.inkFaint),
            ),
        ],
      ),
    );
  }
}

String _rangeLabel(String range) => switch (range) {
  '1h' => '最近 1 小时',
  '24h' => '最近 24 小时',
  _ => '最近 3 小时',
};

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
    this.sub,
  });

  final String label;
  final String value;
  final String? sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x7AFFFFFF)),
      ),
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
          const SizedBox(height: 7),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              height: 1.1,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          if (sub != null) ...[
            const SizedBox(height: 3),
            Text(
              sub!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9, color: AppColors.inkFaint),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.series});

  final MonitorSeries series;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x7AFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _Legend(color: AppColors.accent, label: 'CPU'),
              SizedBox(width: 14),
              _Legend(color: AppColors.infoInk, label: '内存'),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 190,
            width: double.infinity,
            child: CustomPaint(painter: _SeriesPainter(series: series)),
          ),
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

class _SeriesPainter extends CustomPainter {
  _SeriesPainter({required this.series});

  final MonitorSeries series;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0;
    final plot = Rect.fromLTRB(left, 8, size.width - 4, size.height - 20);
    final grid = Paint()
      ..color = const Color(0x14000000)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = plot.top + plot.height * i / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
    }
    void label(String text, Offset offset) {
      final p = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(fontSize: 8, color: AppColors.inkFaint),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, offset);
    }

    for (var i = 0; i <= 4; i++) {
      label('${100 - i * 25}%', Offset(2, plot.top + plot.height * i / 4 - 5));
    }

    void drawLine(List<SeriesPoint> points, Color color) {
      if (points.length < 2) return;
      final minT = points.first.t;
      final maxT = points.last.t;
      final span = math.max(1, maxT - minT);
      final path = Path();
      for (var i = 0; i < points.length; i++) {
        final p = points[i];
        final x = plot.left + (p.t - minT) / span * plot.width;
        final y =
            plot.bottom - (p.cpu.isNaN ? 0 : p.cpu).clamp(0, 1) * plot.height;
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
          ..strokeWidth = 1.8
          ..color = color
          ..strokeCap = StrokeCap.round,
      );
    }

    drawLine(series.host, AppColors.accent);
    // 内存曲线复用 host 的 mem 字段，同样画在 0..1 区间。
    final memLine = [
      for (final p in series.host) SeriesPoint(t: p.t, cpu: p.mem, mem: p.mem),
    ];
    drawLine(memLine, AppColors.infoInk);

    if (series.host.isNotEmpty) {
      final t = DateTime.fromMillisecondsSinceEpoch(series.host.last.t * 1000);
      label(
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
        Offset(plot.right - 28, plot.bottom + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SeriesPainter oldDelegate) =>
      oldDelegate.series != series;
}
