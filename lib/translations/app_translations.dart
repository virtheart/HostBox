import 'package:get/get.dart';
import 'modules/common_translations.dart';
import 'modules/navigation_translations.dart';
import 'modules/home_translations.dart';
import 'modules/monitor_translations.dart';
import 'modules/profile_translations.dart';
import 'modules/server_translations.dart';
import 'modules/project_translations.dart';
import 'modules/deployment_translations.dart';
import 'modules/container_translations.dart';
import 'modules/app_translations.dart' as apps;
import 'modules/database_translations.dart';
import 'modules/language_translations.dart';
import 'modules/swarm_translations.dart';
import 'modules/service_translations.dart';
import 'modules/settings_translations.dart';

/// 应用翻译 - 主文件
/// 
/// 所有翻译已按模块拆分到 modules 目录下：
/// - common_translations.dart - 通用翻译
/// - navigation_translations.dart - 导航相关
/// - home_translations.dart - 首页
/// - monitor_translations.dart - 监控页面
/// - profile_translations.dart - 个人中心
/// - server_translations.dart - 服务器相关
/// - project_translations.dart - 项目
/// - deployment_translations.dart - 部署
/// - container_translations.dart - 容器
/// - app_translations.dart - 应用
/// - database_translations.dart - 数据库
/// - language_translations.dart - 语言设置
/// - swarm_translations.dart - Swarm 集群
/// - service_translations.dart - 服务详情
class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        'zh_CN': _mergeTranslations([
          CommonTranslations.zhCN,
          NavigationTranslations.zhCN,
          HomeTranslations.zhCN,
          MonitorTranslations.zhCN,
          ProfileTranslations.zhCN,
          ServerTranslations.zhCN,
          ProjectTranslations.zhCN,
          DeploymentTranslations.zhCN,
          ContainerTranslations.zhCN,
          apps.AppsTranslations.zhCN,
          DatabaseTranslations.zhCN,
          LanguageTranslations.zhCN,
          SwarmTranslations.translations['zh_CN']!,
          ServiceTranslations.zhCN,
          SettingsTranslations.zhCN,
        ]),
        'en_US': _mergeTranslations([
          CommonTranslations.enUS,
          NavigationTranslations.enUS,
          HomeTranslations.enUS,
          MonitorTranslations.enUS,
          ProfileTranslations.enUS,
          ServerTranslations.enUS,
          ProjectTranslations.enUS,
          DeploymentTranslations.enUS,
          ContainerTranslations.enUS,
          apps.AppsTranslations.enUS,
          DatabaseTranslations.enUS,
          LanguageTranslations.enUS,
          SwarmTranslations.translations['en_US']!,
          ServiceTranslations.enUS,
          SettingsTranslations.enUS,
        ]),
      };

  /// 合并多个翻译 Map
  Map<String, String> _mergeTranslations(List<Map<String, String>> translations) {
    final result = <String, String>{};
    for (final translation in translations) {
      result.addAll(translation);
    }
    return result;
  }
}
