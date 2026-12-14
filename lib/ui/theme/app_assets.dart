/// 图片资源的唯一出口。
///
/// 背景、3D 图标都是从设计稿的素材图集里裁出来的，放在 `assets/images/`。
abstract final class AppAssets {
  /// 品牌标：橙云 + 奶油底的圆角方块，和商店里的应用图标同一张。
  static const logo = 'assets/images/logo.png';

  /// 奶油桃色梦幻渐变背景（整页底图）。
  static const background = 'assets/images/bg_peach.png';

  /// 集群概览卡右侧的 3D 服务器堆叠图。
  static const heroStack = 'assets/images/hero_stack.png';

  /// 概览卡右上角的头像（占位）。
  static const avatar = 'assets/images/avatar.png';

  /// 快捷操作：部署应用 / 新建项目 / 创建容器 / 域名管理。
  static const actionDeploy = 'assets/images/action_deploy_plain.png';
  static const actionProject = 'assets/images/action_project_plain.png';
  static const actionContainer = 'assets/images/action_container_plain.png';
  static const actionDomain = 'assets/images/action_domain_plain.png';

  /// 我的应用：图标。
  static const appCloudBox = 'assets/images/app_cloudbox.png';
  static const appSparkle = 'assets/images/app_sparkle.png';

  /// 最近动态：部署 / 容器 / 镜像。
  static const tlDeploy = 'assets/images/tl_deploy.png';
  static const tlContainer = 'assets/images/tl_container.png';
  static const tlImage = 'assets/images/tl_image.png';
}
