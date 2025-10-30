import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import 'service_detail_controller.dart';
import 'widgets/service_header_widget.dart';
import 'widgets/general_tab_widget.dart';
import 'widgets/database_credentials_widget.dart';
import 'widgets/domains_tab_widget.dart';
import 'widgets/environment_tab_widget.dart';
import 'widgets/preview_deployments_tab_widget.dart';
import 'widgets/monitoring_tab_widget.dart';

/// 服务详情页（支持应用、数据库等多种类型）
class ServiceDetailPage extends GetView<ServiceDetailController> {
  const ServiceDetailPage({super.key});

  // Tab 配置列表
  static const List<Map<String, dynamic>> _tabs = [
    {'key': 'general', 'title': 'General', 'icon': Icons.settings},
    {'key': 'environment', 'title': 'Environment', 'icon': Icons.settings_suggest},
    {'key': 'domains', 'title': 'Domains', 'icon': Icons.language},
    {'key': 'deployments', 'title': 'Deployments', 'icon': Icons.rocket_launch},
    {'key': 'preview', 'title': 'Preview Deployments', 'icon': Icons.visibility},
    {'key': 'schedules', 'title': 'Schedules', 'icon': Icons.schedule},
    {'key': 'volume_backups', 'title': 'Volume Backups', 'icon': Icons.backup},
    {'key': 'logs', 'title': 'Logs', 'icon': Icons.terminal},
    {'key': 'monitoring', 'title': 'Monitoring', 'icon': Icons.show_chart},
    {'key': 'advanced', 'title': 'Advanced', 'icon': Icons.tune},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 顶部导航栏
            const ServiceHeaderWidget(),
            // 内容区域
            Expanded(
              child: Container(
                color: AppColors.background,
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                  return Column(
                    children: [
                      _buildTabBar(),
                      Expanded(
                        child: _buildTabContent(),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建 Tab 栏
  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.textSecondary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Obx(() => Row(
            children: _tabs.asMap().entries.map((entry) {
              final index = entry.key;
              final tab = entry.value;
              final isSelected = controller.currentTabIndex.value == index;
              
              return Padding(
                padding: EdgeInsets.only(
                  right: index < _tabs.length - 1 ? 4 : 0,
                ),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.onTabChanged(index);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tab['icon'] as IconData,
                          size: 16,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tab['title'].toString().tr,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
        ),
      ),
    );
  }

  /// 构建 Tab 内容
  Widget _buildTabContent() {
    return Obx(() {
      final tabLoadingState = controller.tabLoadingStates[controller.currentTabIndex.value];
      
      if (tabLoadingState == true) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      // 根据当前 Tab 索引返回对应的内容
      final currentTab = controller.currentTabIndex.value;
      if (currentTab >= _tabs.length) {
        return _buildPlaceholderTab('Unknown Tab', Icons.help_outline);
      }
      final tabName = _tabs[currentTab]['key'];

      switch (tabName) {
        case 'general':
          return _buildGeneralTab();
        case 'environment':
          return _buildEnvironmentTab();
        case 'domains':
          return _buildDomainsTab();
        case 'deployments':
          return _buildPlaceholderTab('Deployments', Icons.rocket_launch);
        case 'preview':
          return _buildPreviewDeploymentsTab();
        case 'schedules':
          return _buildPlaceholderTab('Schedules', Icons.schedule);
        case 'volume_backups':
          return _buildPlaceholderTab('Volume Backups', Icons.backup);
        case 'logs':
          return _buildPlaceholderTab('Logs', Icons.terminal);
        case 'monitoring':
          return _buildMonitoringTab();
        case 'advanced':
          return _buildPlaceholderTab('Advanced', Icons.tune);
        default:
          return _buildPlaceholderTab('Unknown Tab', Icons.help_outline);
      }
    });
  }

  /// General 标签页
  Widget _buildGeneralTab() {
    // 根据服务类型显示不同的内容
    if (controller.serviceType == 'application') {
      // 应用类型：显示 Provider 和 Build Type
      return const GeneralTabWidget();
    } else if (controller.isDatabaseService) {
      // 数据库类型：显示凭证信息
      return const DatabaseCredentialsWidget();
    } else {
      // 其他类型：显示原有的信息卡片
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        child: Obx(() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 基本信息卡片
            _buildInfoCard(
              title: '基本信息',
              icon: Icons.info_outline,
              children: controller.getGeneralInfo(),
            ),
          ],
        )),
      );
    }
  }

  /// Environment 标签页
  Widget _buildEnvironmentTab() {
    return const EnvironmentTabWidget();
  }

  /// Domains 标签页
  Widget _buildDomainsTab() {
    return const DomainsTabWidget();
  }

  /// Preview Deployments 标签页
  Widget _buildPreviewDeploymentsTab() {
    return const PreviewDeploymentsTabWidget();
  }

  /// Monitoring 标签页
  Widget _buildMonitoringTab() {
    return const MonitoringTabWidget();
  }

  /// 占位符 Tab（未实现的功能）
  Widget _buildPlaceholderTab(String title, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This feature is coming soon',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建信息卡片
  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.1),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

