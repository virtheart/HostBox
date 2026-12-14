import 'package:material_ui/material_ui.dart';

/// 全局色彩的唯一出口。
///
/// 结构：中性色（文字/白面）+ 强调橙 + 一组状态色（在线/告警/异常/信息）。
/// 页面底色不再靠渐变堆，直接用设计给的背景图（见 [AppAssets.background]），
/// 这里只留兜底画布色。
abstract final class AppColors {
  // ---- 中性 ----
  /// 正文色（偏暖的黑，不用纯黑）。
  static const ink = Color(0xFF2B241B);

  /// 次级说明文字。
  static const inkMuted = Color(0xFF7A7062);

  /// 更淡的一档，用在小字、时间戳上。
  static const inkFaint = Color(0xFF9C9183);

  /// 卡片/白面。
  static const surface = Color(0xFFFFFFFF);

  /// 兜底画布色（背景图没铺到的地方）。
  static const canvas = Color(0xFFFCF7EF);

  /// 过渡幕布：比画布稍灰一点的暖白，点阵盖上来时是"纸"而不是"亮斑"。
  static const curtain = Color(0xFFEFEDE7);

  /// 半透明白：卡片底。
  static const glass = Color(0xC7FFFFFF);

  /// 更轻的玻璃层：按钮、图标底。
  static const glassSoft = Color(0x9EFFFFFF);

  /// 发丝线。
  static const line = Color(0x14000000);

  // ---- 强调 ----
  /// 主强调橙：选中胶囊、AI 按钮、关键数字。
  static const accent = Color(0xFFF4550F);

  /// 强调色的亮端，用在渐变弧、图标渐变上。
  static const accentLight = Color(0xFFFFB36B);

  /// 强调色上的文字/图标。
  static const onAccent = Color(0xFFFFFFFF);

  /// 强调色的柔光。
  static const accentSoft = Color(0x33F4550F);

  // ---- 底栏 ----
  /// 导航轨道底色。
  static const track = Color(0xFF121212);

  /// 未选中的圆形泡泡。
  static const trackBubble = Color(0xFF2C2C2E);

  // ---- 状态 ----
  /// 运行中。
  static const okFill = Color(0xFFE3F5E9);
  static const okInk = Color(0xFF2E9B5B);

  /// 警告。
  static const warnFill = Color(0xFFFBEBCB);
  static const warnInk = Color(0xFFB2760A);

  /// 异常。
  static const dangerFill = Color(0xFFFBE1DC);
  static const dangerInk = Color(0xFFCC3B2B);

  /// 中性信息。
  static const infoFill = Color(0xFFE4EDFA);
  static const infoInk = Color(0xFF3E77C8);

  /// 环图的轨道色。
  static const gaugeTrack = Color(0xFFF2E4D6);

  // ---- 骨架屏 ----
  /// 占位块底色（比画布略深，能看出"这一块还没内容"）。
  static const skeleton = Color(0xFFEDE6DC);

  /// 占位块上扫过的高光。
  static const skeletonHighlight = Color(0xFFF9F4EC);

  /// 深底骨架（日志、终端这类暗色面板）。
  static const skeletonDark = Color(0xFF34302A);
  static const skeletonDarkHighlight = Color(0xFF47423A);
}
