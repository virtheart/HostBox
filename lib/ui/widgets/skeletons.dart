import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// 骨架屏：先用灰色占位块把版面占好，等高光扫过一遍，数据到了再原地替换。
///
/// 用法：白卡片放外面，卡里的占位块包一层 [SkeletonShimmer]，
/// 这样高光只扫灰块，不会把整张白卡也刷成渐变。
/// 同一次 build 里创建的 shimmer 从同一帧开始跑，看起来是同一道光扫过整页。
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({
    super.key,
    required this.child,
    this.base = AppColors.skeleton,
    this.highlight = AppColors.skeletonHighlight,
  });

  final Widget child;
  final Color base;
  final Color highlight;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        // 高光从左上扫到右下：-2.2 → 2.2 个 Alignment 单位。
        final x = -2.2 + 4.4 * _c.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(x - 0.7, -0.5),
            end: Alignment(x + 0.7, 0.5),
            colors: [widget.base, widget.highlight, widget.base],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// 一块圆角灰块。宽高按版面给，纯装饰不接事件。
class SkBox extends StatelessWidget {
  const SkBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
    this.color = AppColors.skeleton,
  });

  final double? width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// 白卡片外壳：骨架屏里的卡片和真卡片同一套圆角、描边、投影。
class SkCard extends StatelessWidget {
  const SkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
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
    child: child,
  );
}

/// 通用的「图标块 + 两行文字」列表骨架，域名、通知、项目这些列表共用。
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({
    super.key,
    this.count = 4,
    this.icon = true,
    this.height = 64,
  });

  final int count;
  final bool icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          SkCard(
            padding: const EdgeInsets.all(13),
            child: SizedBox(
              height: height - 26,
              child: SkeletonShimmer(
                child: Row(
                  children: [
                    if (icon) ...[
                      const SkBox(width: 38, height: 38, radius: 12),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SkBox(width: 132, height: 12),
                          // 行高不够时只留一行，避免骨架把小尺寸行撑破
                          if (height - 26 >= 34) ...[
                            const SizedBox(height: 8),
                            const SkBox(width: 208, height: 10),
                          ],
                        ],
                      ),
                    ),
                    const SkBox(width: 44, height: 20, radius: 999),
                  ],
                ),
              ),
            ),
          ),
          if (i != count - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// 项目列表骨架：图标块 + 标题 + 「N 个应用 · 状态」+ 右侧环境徽章。
class SkeletonProjectCards extends StatelessWidget {
  const SkeletonProjectCards({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          SkCard(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: SkeletonShimmer(
              child: Row(
                children: [
                  const SkBox(width: 46, height: 46, radius: 15),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkBox(width: 120, height: 13),
                        SizedBox(height: 8),
                        SkBox(width: 148, height: 10),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  const SkBox(width: 38, height: 20, radius: 8),
                  const SizedBox(width: 8),
                  const SkBox(width: 16, height: 16, radius: 4),
                ],
              ),
            ),
          ),
          if (i != count - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// 容器卡片骨架：身份行 / 指标条 / 三行元信息 / 操作行，和真卡同高。
class SkeletonContainerCards extends StatelessWidget {
  const SkeletonContainerCards({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          SkCard(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: SkeletonShimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            SkBox(width: 138, height: 13),
                            SizedBox(height: 7),
                            SkBox(width: 96, height: 10),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: const [
                          SkBox(width: 48, height: 19, radius: 999),
                          SizedBox(height: 7),
                          SkBox(width: 62, height: 9),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: const [
                        Expanded(child: SkBox(width: 52, height: 22)),
                        SizedBox(width: 18),
                        Expanded(child: SkBox(width: 64, height: 22)),
                        SizedBox(width: 18),
                        Expanded(flex: 2, child: SkBox(width: 120, height: 22)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 11),
                  const SkBox(width: 124, height: 10),
                  const SizedBox(height: 7),
                  const SkBox(width: 96, height: 10),
                  const SizedBox(height: 7),
                  const SkBox(width: 88, height: 10),
                  const SizedBox(height: 12),
                  Row(
                    children: const [
                      SkBox(width: 58, height: 28, radius: 10),
                      SizedBox(width: 8),
                      SkBox(width: 58, height: 28, radius: 10),
                      Spacer(),
                      SkBox(width: 40, height: 12),
                      SizedBox(width: 16),
                      SkBox(width: 40, height: 12),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (i != count - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// 监控页骨架：一张指标卡 + 两张图表卡。
class SkeletonMonitor extends StatelessWidget {
  const SkeletonMonitor({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                for (var r = 0; r < 2; r++) ...[
                  Row(
                    children: const [
                      Expanded(child: _MetricPlaceholder()),
                      SizedBox(width: 10),
                      Expanded(child: _MetricPlaceholder()),
                      SizedBox(width: 10),
                      Expanded(child: _MetricPlaceholder()),
                    ],
                  ),
                  if (r == 0) const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < 2; i++) ...[
            SkCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkBox(width: 84, height: 12),
                  SizedBox(height: 12),
                  SkBox(width: double.infinity, height: 116, radius: 12),
                ],
              ),
            ),
            if (i == 0) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _MetricPlaceholder extends StatelessWidget {
  const _MetricPlaceholder();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: const [
      SkBox(width: 42, height: 9),
      SizedBox(height: 8),
      SkBox(width: 66, height: 18),
      SizedBox(height: 6),
      SkBox(width: double.infinity, height: 4, radius: 2),
    ],
  );
}

/// 首页顶部总览卡骨架：标题 + 三个大数字 + 三个环 + 网络行。
class SkeletonClusterCard extends StatelessWidget {
  const SkeletonClusterCard({super.key});

  @override
  Widget build(BuildContext context) {
    return SkCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: SkeletonShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                SkBox(width: 30, height: 30, radius: 999),
                SizedBox(width: 10),
                SkBox(width: 136, height: 14),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkBox(width: 34, height: 26),
                      SizedBox(height: 7),
                      SkBox(width: 52, height: 10),
                    ],
                  ),
                  if (i != 2) const SizedBox(width: 30),
                ],
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 3; i++)
                  Column(
                    children: const [
                      SkBox(width: 58, height: 58, radius: 999),
                      SizedBox(height: 7),
                      SkBox(width: 40, height: 9),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const SkBox(width: double.infinity, height: 12),
          ],
        ),
      ),
    );
  }
}

/// 画布页骨架：中间一大块画布 + 底部一条日志条。
class SkeletonCanvas extends StatelessWidget {
  const SkeletonCanvas({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: const [
                SkBox(width: 118, height: 52, radius: 14),
                SkBox(width: 118, height: 52, radius: 14),
              ],
            ),
            const SizedBox(height: 18),
            const SkBox(width: double.infinity, height: 300, radius: 18),
            const SizedBox(height: 14),
            const SkBox(width: double.infinity, height: 44, radius: 12),
          ],
        ),
      ),
    );
  }
}

/// 详情抽屉骨架：三个指标格 + 一串键值行。
class SkeletonSheet extends StatelessWidget {
  const SkeletonSheet({super.key, this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                Expanded(
                  child: Container(
                    height: 66,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SkBox(width: 30, height: 9),
                        SizedBox(height: 8),
                        SkBox(width: 52, height: 16),
                      ],
                    ),
                  ),
                ),
                if (i != 2) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                for (var i = 0; i < rows; i++) ...[
                  Row(
                    children: [
                      const SkBox(width: 40, height: 10),
                      const Spacer(),
                      SkBox(width: 96 + (i % 3) * 24, height: 10),
                    ],
                  ),
                  if (i != rows - 1) const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 深色日志面板骨架。
class SkeletonLogLines extends StatelessWidget {
  const SkeletonLogLines({super.key, this.lines = 8});

  final int lines;

  static const _widths = [0.9, 0.72, 0.96, 0.6, 0.84, 0.68, 0.92, 0.5];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) => SkeletonShimmer(
          base: AppColors.skeletonDark,
          highlight: AppColors.skeletonDarkHighlight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < lines; i++) ...[
                SkBox(
                  width: constraints.maxWidth * _widths[i % _widths.length],
                  height: 9,
                  radius: 4,
                  color: AppColors.skeletonDark,
                ),
                if (i != lines - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 设置页骨架：一张告警卡 + 三组列表行，形状和真实页面一致，数据到了直接替换。
class SkeletonSettings extends StatelessWidget {
  const SkeletonSettings({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    SkBox(width: 74, height: 12),
                    Spacer(),
                    SkBox(width: 48, height: 18, radius: 999),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      Expanded(
                        child: SkBox(
                          width: double.infinity,
                          height: 62,
                          radius: 12,
                        ),
                      ),
                      if (i != 2) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                const SkBox(width: 150, height: 9),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var group = 0; group < 3; group++) ...[
            const SkBox(width: 52, height: 10),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < (group == 2 ? 2 : 1); i++) ...[
                    const Row(
                      children: [
                        SkBox(width: 18, height: 18, radius: 6),
                        SizedBox(width: 11),
                        SkBox(width: 76, height: 11),
                        Spacer(),
                        SkBox(width: 110, height: 11),
                      ],
                    ),
                    if (i != (group == 2 ? 2 : 1) - 1)
                      const SizedBox(height: 18),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}
