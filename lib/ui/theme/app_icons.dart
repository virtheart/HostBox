import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

/// 图标数据：Hugeicons 的矢量描述（24×24 视图框）。
typedef AppIconData = List<List<dynamic>>;

/// 全 App 统一使用 Hugeicons（stroke rounded 风格），按语义命名，页面不直接引用具体图标。
abstract final class AppIcons {
  static const back = HugeIcons.strokeRoundedArrowLeft01;
  static const arrowUp = HugeIcons.strokeRoundedArrowUp01;
  static const arrowDown = HugeIcons.strokeRoundedArrowDown01;
  static const chevronRight = HugeIcons.strokeRoundedChevronRight;
  static const expandMore = HugeIcons.strokeRoundedUnfoldMoreDown;
  static const expandLess = HugeIcons.strokeRoundedUnfoldMoreUp;
  static const close = HugeIcons.strokeRoundedCancel01;
  static const add = HugeIcons.strokeRoundedAdd01;
  static const addCircle = HugeIcons.strokeRoundedAddCircle;
  static const check = HugeIcons.strokeRoundedCheck;
  static const checkCircle = HugeIcons.strokeRoundedCheckmarkCircle02;
  static const more = HugeIcons.strokeRoundedMoreHorizontal;
  static const info = HugeIcons.strokeRoundedInformationCircle;
  static const delete = HugeIcons.strokeRoundedDelete01;

  static const home = HugeIcons.strokeRoundedHome01;
  static const folder = HugeIcons.strokeRoundedFolder01;
  static const file = HugeIcons.strokeRoundedFile01;
  static const container = HugeIcons.strokeRoundedBox;
  static const monitor = HugeIcons.strokeRoundedActivity05;
  static const monitorActive = HugeIcons.strokeRoundedPulse01;
  static const server = HugeIcons.strokeRoundedServerStack01;
  static const database = HugeIcons.strokeRoundedDatabase;
  static const globe = HugeIcons.strokeRoundedGlobe;
  static const publicGlobe = HugeIcons.strokeRoundedGlobe02;
  static const linkOff = HugeIcons.strokeRoundedUnlink01;
  static const cloud = HugeIcons.strokeRoundedCloud;
  static const cloudOff = HugeIcons.strokeRoundedCloudOff;
  static const wifiOff = HugeIcons.strokeRoundedWifiOff01;
  static const keyOff = HugeIcons.strokeRoundedLockKey;
  static const users = HugeIcons.strokeRoundedUserMultiple;
  static const devices = HugeIcons.strokeRoundedComputer;
  static const edit = HugeIcons.strokeRoundedPencilEdit01;
  static const eye = HugeIcons.strokeRoundedView;
  static const eyeOff = HugeIcons.strokeRoundedViewOff;
  static const bell = HugeIcons.strokeRoundedNotification03;
  static const clock = HugeIcons.strokeRoundedClock01;
  static const chart = HugeIcons.strokeRoundedBarChart;
  static const history = HugeIcons.strokeRoundedHistory;
  static const hourglass = HugeIcons.strokeRoundedHourglass;
  static const rocket = HugeIcons.strokeRoundedRocket;
  static const save = HugeIcons.strokeRoundedSave;
  static const list = HugeIcons.strokeRoundedListView;
  static const receipt = HugeIcons.strokeRoundedReceipt;
  static const external = HugeIcons.strokeRoundedExternalLink;
  static const tool = HugeIcons.strokeRoundedTools;
  static const code = HugeIcons.strokeRoundedCode;
  static const test = HugeIcons.strokeRoundedTestTube;
  static const cpu = HugeIcons.strokeRoundedCpu;
  static const network = HugeIcons.strokeRoundedNetwork;
  static const play = HugeIcons.strokeRoundedPlay;
  static const pause = HugeIcons.strokeRoundedPause;
  static const power = HugeIcons.strokeRoundedPower;
  static const terminal = HugeIcons.strokeRoundedTerminal;

  static const ai = HugeIcons.strokeRoundedAiMagic;
  static const aiChat = HugeIcons.strokeRoundedAiChat01;
  static const think = HugeIcons.strokeRoundedAiBrain01;
  static const search = HugeIcons.strokeRoundedGlobalSearch;
  static const chat = HugeIcons.strokeRoundedBubbleChat;
  static const chatAdd = HugeIcons.strokeRoundedChatAdd01;
  static const refresh = HugeIcons.strokeRoundedRefresh;
  static const layers = HugeIcons.strokeRoundedLayers01;
  static const download = HugeIcons.strokeRoundedDownload01;
  static const stop = HugeIcons.strokeRoundedStop;
  static const stopCircle = HugeIcons.strokeRoundedStopCircle;

  static const error = HugeIcons.strokeRoundedAlertCircle;
  static const errorFill = HugeIcons.strokeRoundedAlert01;
  static const alert = HugeIcons.strokeRoundedAlert02;
  static const warning = HugeIcons.strokeRoundedAlertDiamond;
}

/// 替代 Material `Icon`：默认尺寸、颜色跟随 IconTheme。
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.strokeWidth,
  });

  final AppIconData icon;
  final double? size;
  final Color? color;
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final resolvedSize = size ?? theme.size;
    final iconWidget = HugeIcon(
      icon: icon,
      size: resolvedSize,
      color: color ?? theme.color,
      strokeWidth: strokeWidth,
    );
    if (resolvedSize == null) return iconWidget;
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(dimension: resolvedSize, child: iconWidget),
    );
  }
}

/// 把图标数据展开成 24×24 坐标系的路径（供 Canvas 直接绘制）。
Path appIconPath(AppIconData icon) {
  final path = Path();
  for (final el in icon) {
    final tag = '${el[0]}';
    final attrs = el.length > 1 && el[1] is Map
        ? Map<String, dynamic>.from(el[1] as Map)
        : const {};
    switch (tag) {
      case 'circle':
        path.addOval(
          Rect.fromCircle(
            center: Offset(_n(attrs['cx']), _n(attrs['cy'])),
            radius: _n(attrs['r']),
          ),
        );
      case 'ellipse':
        final cx = _n(attrs['cx']);
        final cy = _n(attrs['cy']);
        final rx = _n(attrs['rx']);
        final ry = _n(attrs['ry']);
        path.addOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: rx * 2,
            height: ry * 2,
          ),
        );
      case 'rect':
        path.addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              _n(attrs['x']),
              _n(attrs['y']),
              _n(attrs['width']),
              _n(attrs['height']),
            ),
            Radius.circular(_n(attrs['r'] ?? attrs['rx'] ?? 0)),
          ),
        );
      case 'line':
        path.moveTo(_n(attrs['x1']), _n(attrs['y1']));
        path.lineTo(_n(attrs['x2']), _n(attrs['y2']));
      case 'path':
        _parseD(path, '${attrs['d'] ?? ''}');
    }
  }
  return path;
}

/// 在 Canvas 上以 [size] 像素绘制图标，中心落在 [center]。
void paintAppIcon(
  Canvas canvas,
  AppIconData icon,
  Offset center,
  Color color,
  double size,
) {
  canvas.save();
  canvas.translate(center.dx - size / 2, center.dy - size / 2);
  canvas.scale(size / 24);
  final fill = Paint()
    ..color = color
    ..style = PaintingStyle.fill;
  for (final el in icon) {
    final attrs = el.length > 1 && el[1] is Map
        ? Map<String, dynamic>.from(el[1] as Map)
        : const {};
    final filled = '${attrs['fill'] ?? 'none'}' != 'none';
    final stroked =
        attrs.containsKey('stroke') && '${attrs['stroke']}' != 'none';
    if (!filled && !stroked) continue;
    final p = appIconPath([el]);
    if (filled) canvas.drawPath(p, fill);
    if (stroked) {
      canvas.drawPath(
        p,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = _n(attrs['strokeWidth'] ?? 1.5)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }
  canvas.restore();
}

double _n(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? 0}') ?? 0;

final _numRe = RegExp(r'-?\d*\.?\d+(?:e-?\d+)?');
final _cmdRe = RegExp(r'[A-Za-z]');

/// 解析 SVG path d（支持 M/L/H/V/C/Z 及其相对坐标写法）。
void _parseD(Path path, String d) {
  final cmds = _cmdRe.allMatches(d).toList();
  var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
  for (var i = 0; i < cmds.length; i++) {
    final cmd = cmds[i].group(0)!;
    final end = i + 1 < cmds.length ? cmds[i + 1].start : d.length;
    final nums = _numRe
        .allMatches(d.substring(cmds[i].end, end))
        .map((m) => double.parse(m.group(0)!))
        .toList();
    final rel = cmd == cmd.toLowerCase();
    double px(double v) => rel ? x + v : v;
    double py(double v) => rel ? y + v : v;
    var k = 0;
    switch (cmd.toUpperCase()) {
      case 'M':
        while (k + 1 < nums.length) {
          if (k == 0) {
            x = px(nums[k]);
            y = py(nums[k + 1]);
            startX = x;
            startY = y;
            path.moveTo(x, y);
          } else {
            x = px(nums[k]);
            y = py(nums[k + 1]);
            path.lineTo(x, y);
          }
          k += 2;
        }
      case 'L':
        while (k + 1 < nums.length) {
          x = px(nums[k]);
          y = py(nums[k + 1]);
          path.lineTo(x, y);
          k += 2;
        }
      case 'H':
        for (; k < nums.length; k++) {
          x = px(nums[k]);
          path.lineTo(x, y);
        }
      case 'V':
        for (; k < nums.length; k++) {
          y = py(nums[k]);
          path.lineTo(x, y);
        }
      case 'C':
        while (k + 5 < nums.length) {
          path.cubicTo(
            px(nums[k]),
            py(nums[k + 1]),
            px(nums[k + 2]),
            py(nums[k + 3]),
            x = px(nums[k + 4]),
            y = py(nums[k + 5]),
          );
          k += 6;
        }
      case 'Z':
        path.close();
        x = startX;
        y = startY;
      default:
        break;
    }
  }
}
