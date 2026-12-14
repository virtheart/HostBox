/// 展示用的格式化：字节数、相对时间、运行时长。
library;

String formatBytes(num? bytes) {
  if (bytes == null || bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var i = 0;
  while (value >= 1024 && i < units.length - 1) {
    value /= 1024;
    i++;
  }
  final digits = value >= 100 || i == 0 ? 0 : (value >= 10 ? 1 : 2);
  return '${value.toStringAsFixed(digits)} ${units[i]}';
}

String formatPercent(double value) => '${(value * 100).clamp(0, 100).round()}%';

/// 带一位小数的百分比，监控页的大字当前值用它，12.4% 比 12% 更能看出变化。
String formatPercent1(double value) => '${(value * 100).clamp(0, 100).toStringAsFixed(1)}%';

/// 网络和磁盘 IO 的速率：字节/秒。
String formatRate(num? bytesPerSec) => '${formatBytes(bytesPerSec)}/s';

/// 把后端的 RFC3339 时间改成「x 分钟前」这种短文案，解析失败就原样返回。
String relativeTime(String? raw) {
  if (raw == null || raw.isEmpty) return '—';
  final t = DateTime.tryParse(raw);
  if (t == null) return raw;
  final diff = DateTime.now().difference(t);
  if (diff.inSeconds.abs() < 60) return '刚刚';
  if (diff.inMinutes.abs() < 60) return '${diff.inMinutes.abs()} 分钟前';
  if (diff.inHours.abs() < 24) return '${diff.inHours.abs()} 小时前';
  if (diff.inDays.abs() < 30) return '${diff.inDays.abs()} 天前';
  return '${t.year}-${_two(t.month)}-${_two(t.day)}';
}

String formatUptime(int seconds) {
  if (seconds <= 0) return '—';
  final d = seconds ~/ 86400;
  final h = (seconds % 86400) ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (d > 0) return '$d 天 $h 小时';
  if (h > 0) return '$h 小时 $m 分';
  return '$m 分钟';
}

String _two(int n) => n.toString().padLeft(2, '0');
