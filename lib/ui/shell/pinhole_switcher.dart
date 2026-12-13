import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Tab 切换过渡：复刻 localhost:3000 那套「针孔幕布」。
///
/// 原站的做法（`RouteTransitionOverlay` + `LoadingCurtain`）：
///   1. cover  整块点阵幕布从四角向中心合拢，中间的圆形针孔收到 0 → 全屏被点阵盖住
///   2. 换页（此刻完全看不见，所以页面本身不做任何位移动画）
///   3. reveal 针孔从 0 张回对角线外 → 点阵散开，新页露出来
/// 幕布颜色用暖白，点阵像网点印刷；洞口边缘是 0.8 的软过渡，合拢前最后 8%
/// 会把针孔补满，避免中心留一个"没合上"的小圆。
///
/// 和原站一样，只有一张幕布驱动整个过程，页面本身只做显隐切换（State 全程保留）。
class PinholeSwitcher extends StatefulWidget {
  const PinholeSwitcher({
    super.key,
    required this.index,
    required this.children,
  });

  /// 当前显示的页。
  final int index;

  /// 全部页面，索引与 [index] 对应。
  final List<Widget> children;

  @override
  State<PinholeSwitcher> createState() => _PinholeSwitcherState();
}

enum _Phase { idle, cover, reveal }

class _PinholeSwitcherState extends State<PinholeSwitcher>
    with SingleTickerProviderStateMixin {
  /// 幕布合拢。
  static const _coverDuration = Duration(milliseconds: 520);

  /// 针孔张开。
  static const _revealDuration = Duration(milliseconds: 620);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _coverDuration,
    value: 0,
  )..addStatusListener(_onStatus);

  /// 幕布下面真正在显示的那一页。等于 [widget.index] 才算到位。
  late int _shown = widget.index;

  _Phase _phase = _Phase.idle;

  @override
  void didUpdateWidget(PinholeSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _drive();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 目标页和当前页不一致：先盖满；一致：直接展开（覆盖"中途反悔"的情况）。
  void _drive() {
    final needSwitch = widget.index != _shown;
    switch (_phase) {
      case _Phase.idle:
        if (needSwitch) _cover();
      case _Phase.cover:
        if (!needSwitch) _reveal(); // 盖到一半又点回原页，直接散开
      case _Phase.reveal:
        if (needSwitch) _cover(); // 正在散开又要切，先重新盖满
    }
  }

  void _cover() {
    _phase = _Phase.cover;
    _controller
        .animateTo(1, duration: _coverDuration, curve: const _CustomCubic())
        .ignore();
  }

  void _reveal() {
    _phase = _Phase.reveal;
    _controller
        .animateBack(0, duration: _revealDuration, curve: const _CustomCubic())
        .ignore();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _phase == _Phase.cover) {
      // 全遮住的这一帧换页，用户看不到任何跳变。
      setState(() => _shown = widget.index);
      _reveal();
      return;
    }
    if (status == AnimationStatus.dismissed && _phase == _Phase.reveal) {
      _phase = _Phase.idle;
      if (widget.index != _shown) _drive();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          Offstage(
            offstage: i != _shown,
            child: KeyedSubtree(key: ValueKey(i), child: widget.children[i]),
          ),
        // 幕布：静止（p == 0）时不绘制、不接事件，零开销。
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress = _controller.value;
            if (progress <= 0.0001) return const SizedBox.shrink();
            return AbsorbPointer(
              child: CustomPaint(
                painter: _DottedCurtainPainter(progress: progress),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// 原站的 `customCubic`，包成 Curve 给 AnimationController 用。
class _CustomCubic extends Curve {
  const _CustomCubic();

  @override
  double transformInternal(double t) => _ease(t);
}

/// 原站用的曲线（模块 29090 的 `customCubic`）：x 用 P1x=0.66 / P2x=0.01 的
/// 贝塞尔压缩时间轴，y 是标准 smoothstep `3t²-2t³`。这里 1:1 移植，别换成
/// `Curves.easeInOutCubic`，起手和收尾的手感不一样。
double _ease(double x) {
  if (x <= 0) return 0;
  if (x >= 1) return 1;
  const p1x = 0.66, p2x = 0.01;
  final a = 3 * p1x;
  final b = -6 * p1x + 3 * p2x;
  final c = 3 * p1x - 3 * p2x + 1;

  double bez(double t) => ((c * t + b) * t + a) * t;
  double deriv(double t) => (3 * c * t + 2 * b) * t + a;

  // 牛顿法，失败再二分，和原站同一套求解。
  var t = x;
  for (var i = 0; i < 8; i++) {
    final err = bez(t) - x;
    final d = deriv(t);
    if (err.abs() < 1e-7) return 3 * t * t - 2 * t * t * t;
    if (d.abs() < 1e-7) break;
    t -= err / d;
  }
  var lo = 0.0, hi = 1.0;
  t = x;
  for (var i = 0; i < 40; i++) {
    final v = bez(t);
    if ((v - x).abs() < 1e-7) break;
    if (x > v) {
      lo = t;
    } else {
      hi = t;
    }
    t = (lo + hi) / 2;
  }
  return 3 * t * t - 2 * t * t * t;
}

/// 点阵幕布。
///
/// 每个 16pt 的格子里画一个圆点，点的半径由"到圆心的距离"换算出的遮罩 alpha
/// 决定：洞内 alpha=0（点小到看不见），洞外 alpha=1（点铺满格子，看起来是实色）。
/// 所以下落的不是一层色块，而是一片从边缘长出来、越往里越密的网点。
class _DottedCurtainPainter extends CustomPainter {
  _DottedCurtainPainter({required this.progress});

  /// 0 = 全透明，1 = 完全盖住。
  final double progress;

  /// 网格边长（逻辑像素），对应原站 `pixelSize = 16 × dpr`。
  static const _cell = 16.0;

  /// 洞口边缘软过渡宽度，对应原站 `uFeather = 0.8`。
  static const _feather = 0.8;

  static double _smoothstep(double e0, double e1, double x) {
    if (e1 <= e0) return x < e0 ? 0 : 1;
    final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    // 洞口半径：从"覆盖对角线"收到 0。bMax = sqrt(max(ar,1/ar)²+1)。
    final ar = w / h;
    final diag = math.max(ar, 1 / ar);
    final bMax = math.sqrt(diag * diag + 1);
    final radius = bMax * (1 - progress);
    final edge = math.max(_feather, radius * 0.12);
    // 最后 8% 把针孔填满，收尾才不会有残留的小圆点。
    final fillMix = _smoothstep(0.92, 1.0, progress);

    final paint = Paint()
      ..color = AppColors.curtain
      ..isAntiAlias = true;

    final cols = (w / _cell).ceil();
    final rows = (h / _cell).ceil();
    final maxRadius = _cell * 0.8; // alpha=1 时铺满格子（0.8 > 半格对角线 0.707）

    for (var row = 0; row < rows; row++) {
      final cy = (row + 0.5) * _cell;
      for (var col = 0; col < cols; col++) {
        final cx = (col + 0.5) * _cell;
        // 归一化到 -1..1，并按宽高比拉齐（竖屏时纵向被放大）。
        var nx = cx / w * 2 - 1;
        var ny = cy / h * 2 - 1;
        if (ar > 1) {
          nx *= ar;
        } else {
          ny /= ar;
        }
        final d = math.sqrt(nx * nx + ny * ny);
        final hole = _smoothstep(radius, radius + edge, d);
        final alpha = hole + (1 - hole) * fillMix;
        if (alpha <= 0.002) continue;
        canvas.drawCircle(Offset(cx, cy), maxRadius * alpha, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DottedCurtainPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
