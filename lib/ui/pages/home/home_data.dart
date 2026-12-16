import '../../theme/app_assets.dart';

/// 首页要展示的一屏数据：一台服务器上的 Docker 概况。
///
/// 现在全是示例值，接后端时只换数据源，组件不用动。
class HomeSnapshot {
  const HomeSnapshot({
    required this.workspace,
    required this.host,
    required this.connected,
    required this.projectCount,
    required this.containerCount,
    required this.domainCount,
    required this.load,
    required this.cpu,
    required this.memory,
    required this.storage,
    required this.netRx,
    required this.netTx,
    required this.actions,
    required this.cloudApps,
    required this.activities,
    this.healthLevel = AppStatus.running,
    this.healthTitle = '服务器运行正常',
    this.healthSubtitle = '一切运行良好，继续保持',
  });

  final String workspace;

  /// 当前服务器的地址，显示在标题下面。
  final String host;
  final bool connected;

  final int projectCount;
  final int containerCount;
  final int domainCount;

  /// 1 分钟负载 / CPU 核数，1.0 表示刚好跑满，超过 1 就是排队。
  final double load;

  /// 0..1，环图按这个比例画。
  final double cpu;
  final double memory;
  final double storage;

  /// 当前的网络下行 / 上行速率，字节/秒。
  final double netRx;
  final double netTx;

  final List<QuickAction> actions;
  final List<CloudApp> cloudApps;
  final List<ActivityItem> activities;
  final AppStatus healthLevel;
  final String healthTitle;
  final String healthSubtitle;
}

/// 快捷操作。
class QuickAction {
  const QuickAction({required this.label, required this.icon});

  final String label;
  final String icon;
}

/// 应用与主机健康状态：运行中 / 进行中 / 已停止 / 未部署 / 警告 / 异常。
enum AppStatus { running, progressing, stopped, draft, warning, error }

class CloudApp {
  const CloudApp({
    this.projectId,
    required this.name,
    required this.project,
    required this.domain,
    required this.updated,
    required this.status,
    required this.icon,
    this.statusLabel,
    this.statusReason,
  });

  final int? projectId;
  final String name;
  final String project;
  final String domain;
  final String updated;
  final AppStatus status;
  final String icon;
  final String? statusLabel;
  final String? statusReason;
}

/// 动态的一条记录。
class ActivityItem {
  const ActivityItem({
    required this.title,
    required this.detail,
    required this.time,
    required this.icon,
  });

  final String title;
  final String detail;
  final String time;
  final String icon;
}

/// 示例数据，用来把首页填满。
const demoHome = HomeSnapshot(
  workspace: '我的工作空间',
  host: '101.201.76.156',
  connected: true,
  projectCount: 8,
  containerCount: 36,
  domainCount: 12,
  load: 0.12,
  cpu: 0.38,
  memory: 0.62,
  storage: 0.45,
  netRx: 0,
  netTx: 0,
  actions: [
    QuickAction(label: '应用商店', icon: AppAssets.actionDeploy),
    QuickAction(label: '新建项目', icon: AppAssets.actionProject),
    QuickAction(label: '域名管理', icon: AppAssets.actionDomain),
    QuickAction(label: '镜像管理', icon: AppAssets.actionContainer),
  ],
  cloudApps: [
    CloudApp(
      name: '灵构界后台',
      project: '灵构界 · production',
      domain: 'https://linggoujie.com',
      updated: '更新于 2 小时前',
      status: AppStatus.running,
      icon: AppAssets.appCloudBox,
    ),
    CloudApp(
      name: 'AI 创作平台',
      project: 'AI 平台 · production',
      domain: 'https://ai.linggoujie.com',
      updated: '更新于 3 小时前',
      status: AppStatus.running,
      icon: AppAssets.appSparkle,
    ),
  ],
  activities: [
    ActivityItem(
      title: '应用部署成功',
      detail: '灵构界后台 · production',
      time: '2 小时前',
      icon: AppAssets.tlDeploy,
    ),
    ActivityItem(
      title: '容器重启',
      detail: 'web-7f9d6c8',
      time: '3 小时前',
      icon: AppAssets.tlContainer,
    ),
    ActivityItem(
      title: '镜像更新完成',
      detail: 'registry.cn/app:v2.0.1',
      time: '5 小时前',
      icon: AppAssets.tlImage,
    ),
  ],
);
