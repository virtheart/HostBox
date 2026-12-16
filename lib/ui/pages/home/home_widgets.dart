import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../theme/app_assets.dart';
import '../../theme/app_colors.dart';
import 'home_data.dart';
import '../../theme/app_icons.dart';

/// 顶部服务器卡：运行状态 + 3D 服务器图 + 三项统计 + 三个资源环。
class ClusterCard extends StatelessWidget {
  const ClusterCard({
    super.key,
    required this.snapshot,
    this.onProjectsTap,
    this.onContainersTap,
    this.onDomainsTap,
    this.onMonitorTap,
  });

  final HomeSnapshot snapshot;
  final VoidCallback? onProjectsTap;
  final VoidCallback? onContainersTap;
  final VoidCallback? onDomainsTap;
  final VoidCallback? onMonitorTap;

  @override
  Widget build(BuildContext context) {
    final (badgeColor, badgeIcon) = switch (snapshot.healthLevel) {
      AppStatus.running ||
      AppStatus.stopped ||
      AppStatus.draft => (AppColors.okInk, AppIcons.check),
      AppStatus.progressing => (AppColors.infoInk, AppIcons.rocket),
      AppStatus.warning => (AppColors.warnInk, AppIcons.info),
      AppStatus.error => (AppColors.dangerInk, AppIcons.error),
    };
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x8CFFFFFF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // 3D 服务器图压在卡片右上角，往右出血一点，被圆角裁掉。
          Positioned(
            right: -6,
            top: 2,
            child: Image.asset(
              AppAssets.heroStack,
              width: 112,
              fit: BoxFit.contain,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 62,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: badgeColor,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(
                          badgeIcon,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 100),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                snapshot.healthTitle,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      snapshot.healthSubtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        height: 1.35,
                                        color: AppColors.inkMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const AppIcon(
                                    AppIcons.aiChat,
                                    size: 11,
                                    color: AppColors.accentLight,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    _Stat(
                      value: snapshot.projectCount.toString().padLeft(2, '0'),
                      label: '项目',
                      onTap: onProjectsTap,
                    ),
                    _Stat(
                      value: '${snapshot.containerCount}',
                      label: '运行中容器',
                      onTap: onContainersTap,
                    ),
                    _Stat(
                      value: '${snapshot.domainCount}',
                      label: '已绑定域名',
                      onTap: onDomainsTap,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, thickness: 1, color: AppColors.line),
                const SizedBox(height: 12),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onMonitorTap,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          AppIcon(AppIcons.chart, size: 13, color: AppColors.accent),
                          SizedBox(width: 6),
                          Text(
                            '资源使用率',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _Gauge(value: snapshot.load, label: '负载'),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _Gauge(value: snapshot.cpu, label: 'CPU'),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _Gauge(value: snapshot.memory, label: '内存'),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _Gauge(value: snapshot.storage, label: '存储'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _NetStat(
                          icon: AppIcons.arrowUp,
                          color: AppColors.accent,
                          label: '上行',
                          value: snapshot.netTx,
                        ),
                        Container(
                          width: 1,
                          height: 12,
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          color: AppColors.line,
                        ),
                        _NetStat(
                          icon: AppIcons.arrowDown,
                          color: AppColors.infoInk,
                          label: '下行',
                          value: snapshot.netRx,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 网络单项：箭头 + 速率 + 标签，底色比资源环更淡，作为补充信息。
class _NetStat extends StatelessWidget {
  const _NetStat({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final AppIconData icon;
  final Color color;
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIcon(icon, size: 11, color: color),
        const SizedBox(width: 4),
        Text(
          formatRate(value),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 9.5, color: AppColors.inkFaint),
        ),
      ],
    );
  }
}

/// 统计项：大数字 + 小标签。
class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.onTap,
  });

  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final column = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 25,
              height: 1.1,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
    return Expanded(child: column);
  }
}

/// 资源环：从正下方顺时针画，弧长按 0..1 的进度，圆弧本身带橙到浅橙的渐变。
class _Gauge extends StatelessWidget {
  const _Gauge({required this.value, required this.label});

  final double value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 58,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: value),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) {
          return CustomPaint(
            painter: _GaugePainter(progress: animated),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(animated * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.progress});

  final double progress;

  static const _stroke = 4.5;
  static const _start = math.pi / 2; // 正下方

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - _stroke / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..color = AppColors.gaugeTrack,
    );

    // 负载可能超过 100%（排队中），环画满即可，数字仍照实显示。
    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    if (sweep < 0.01) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: _start,
        endAngle: _start + sweep,
        colors: const [AppColors.accentLight, AppColors.accent],
      ).createShader(rect);

    canvas.drawArc(rect, _start, sweep, false, paint);
  }

  @override
  bool shouldRepaint(_GaugePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// 四个快捷操作。
class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({
    super.key,
    required this.actions,
    required this.onTap,
  });

  final List<QuickAction> actions;
  final ValueChanged<QuickAction> onTap;

  /// 紧凑间距，四张等宽卡片铺满首页内容区，不再留过大空隙。
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: _gap,
      children: [
        for (final action in actions)
          Expanded(
            child: _ActionTile(action: action, onTap: () => onTap(action)),
          ),
      ],
    );
  }
}

class _ActionTile extends StatefulWidget {
  const _ActionTile({required this.action, required this.onTap});

  final QuickAction action;
  final VoidCallback onTap;

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Container(
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xEBFFFFFF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xA6FFFFFF)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0E2B241B),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                widget.action.icon,
                width: 28,
                height: 28,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 7),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.action.label,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 分区标题：橙色小竖条 + 标题 + 右侧"查看全部"。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 13,
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const Spacer(),
        if (action != null)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: Row(
              children: [
                Text(
                  action!,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkMuted,
                  ),
                ),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 15,
                  color: AppColors.inkMuted,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 应用卡：图标、名称、状态、项目、域名、更新时间。
class CloudAppCard extends StatelessWidget {
  const CloudAppCard({super.key, required this.item, this.onTap, this.onMore});

  final CloudApp item;
  final VoidCallback? onTap;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x7AFFFFFF)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                item.icon,
                width: 32,
                height: 32,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      StatusPill(status: item.status, label: item.statusLabel),
                      const SizedBox(width: 5),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onMore,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: Color(0x66FFFFFF),
                            shape: BoxShape.circle,
                          ),
                          child: const AppIcon(
                            AppIcons.more,
                            size: 14,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '项目：${item.project}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const AppIcon(
                        AppIcons.publicGlobe,
                        size: 11,
                        color: AppColors.inkFaint,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          item.domain,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(width: 1, height: 9, color: AppColors.line),
                      const SizedBox(width: 7),
                      const AppIcon(
                        AppIcons.clock,
                        size: 11,
                        color: AppColors.inkFaint,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        item.updated,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 状态胶囊：运行中 / 部署中 / 已停止 / 未部署 / 部分运行 / 异常。
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status, this.label});

  final AppStatus status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (fill, ink, defaultLabel) = switch (status) {
      AppStatus.running => (AppColors.okFill, AppColors.okInk, '运行中'),
      AppStatus.progressing => (AppColors.infoFill, AppColors.infoInk, '部署中…'),
      AppStatus.warning => (AppColors.warnFill, AppColors.warnInk, '部分运行'),
      AppStatus.stopped => (
        const Color(0x142B241B),
        AppColors.inkMuted,
        '已停止',
      ),
      AppStatus.draft => (
        const Color(0x142B241B),
        AppColors.inkFaint,
        '未部署',
      ),
      AppStatus.error => (AppColors.dangerFill, AppColors.dangerInk, '异常'),
    };
    final text = (label != null && label!.trim().isNotEmpty)
        ? label!.trim()
        : defaultLabel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == AppStatus.progressing)
            SizedBox(
              width: 8,
              height: 8,
              child: CircularProgressIndicator(strokeWidth: 1.5, color: ink),
            )
          else
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
            ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// 最近动态：左边一条竖线串起来的图标，右边标题、说明和时间。
class ActivityTimeline extends StatelessWidget {
  const ActivityTimeline({super.key, required this.items});

  final List<ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          _ActivityRow(item: items[i], isLast: i == items.length - 1),
      ],
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item, required this.isLast});

  final ActivityItem item;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                if (!isLast)
                  Positioned(
                    top: 26,
                    bottom: 0,
                    child: Container(width: 1.4, color: Color(0x1F000000)),
                  ),
                Container(
                  width: 26,
                  height: 26,
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                    color: AppColors.glassSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Image.asset(item.icon, fit: BoxFit.contain),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 5, bottom: isLast ? 0 : 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.time,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
