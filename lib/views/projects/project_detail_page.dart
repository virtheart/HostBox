import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../widgets/common/index.dart';
import '../../models/project_model.dart';
import 'project_detail_controller.dart';

/// 项目详情页面
class ProjectDetailPage extends GetView<ProjectDetailController> {
  const ProjectDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 初始化控制器
    Get.put(ProjectDetailController());
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.green.withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 页面头部
              _buildHeader(),
              const SizedBox(height: 20),
              
              // 统计卡片
              _buildStatsCards(),
              const SizedBox(height: 20),
              
              // 环境选择器
              _buildEnvironmentSelector(),
              const SizedBox(height: 16),
              
              // 应用列表
              Expanded(
                child: _buildAppList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  /// 构建页面头部
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 返回区域（可滑动返回）
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.arrow_back_ios,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  Text(
                    'back'.tr,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // 项目标题和描述
          Text(
            controller.project.name,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          if (controller.project.description != null && 
              controller.project.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              controller.project.description!,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
  
  /// 构建统计卡片
  Widget _buildStatsCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'project_detail_total_apps'.tr,
              controller.totalApps.toString(),
              AppColors.primary,
              Icons.apps,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              'project_detail_running_apps'.tr,
              controller.runningApps.toString(),
              AppColors.green,
              Icons.play_circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              'project_detail_stopped_apps'.tr,
              controller.stoppedApps.toString(),
              AppColors.textSecondary,
              Icons.stop_circle,
            ),
          ),
          if (controller.errorApps > 0) ...[
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'project_detail_error_apps'.tr,
                controller.errorApps.toString(),
                AppColors.volcano,
                Icons.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
  
  /// 构建统计卡片项
  Widget _buildStatCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
  
  /// 构建环境选择器
  Widget _buildEnvironmentSelector() {
    if (controller.project.environments == null || 
        controller.project.environments!.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'project_detail_environments'.tr,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Obx(() => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(
                controller.project.environments!.length,
                (index) {
                  final env = controller.project.environments![index];
                  final isSelected = controller.selectedEnvironmentIndex.value == index;
                  
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => controller.changeEnvironment(index),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? AppColors.primary : AppColors.border,
                          ),
                        ),
                        child: Text(
                          env.name,
                          style: TextStyle(
                            color: isSelected ? Colors.white : AppColors.textPrimary,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          )),
        ],
      ),
    );
  }
  
  /// 构建应用列表
  Widget _buildAppList() {
    return Obx(() {
      if (controller.project.environments == null || 
          controller.project.environments!.isEmpty) {
        return EmptyState(
          icon: Icons.apps,
          message: 'project_detail_no_apps'.tr,
          description: 'project_detail_no_apps_desc'.tr,
        );
      }
      
      final env = controller.project.environments![
        controller.selectedEnvironmentIndex.value
      ];
      
      final apps = env.applications ?? [];
      final composes = env.compose ?? [];
      final totalItems = apps.length + composes.length;
      
      if (totalItems == 0) {
        return EmptyState(
          icon: Icons.apps,
          message: 'project_detail_no_apps'.tr,
          description: 'project_detail_no_apps_desc'.tr,
        );
      }
      
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: totalItems,
        itemBuilder: (context, index) {
          if (index < apps.length) {
            return _buildAppItem(apps[index]);
          } else {
            return _buildComposeItem(composes[index - apps.length]);
          }
        },
      );
    });
  }
  
  /// 构建应用项
  Widget _buildAppItem(ApplicationModel app) {
    return AnimatedListItem(
      index: 0,
      animation: controller.animationController,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => controller.viewApp(app),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.web,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        app.appName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(app.applicationStatus),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  /// 构建Compose项
  Widget _buildComposeItem(ComposeModel compose) {
    return AnimatedListItem(
      index: 0,
      animation: controller.animationController,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => controller.viewCompose(compose),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.purple.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.layers,
                    color: AppColors.purple,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            compose.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.purple.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Compose',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.purple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        compose.appName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(compose.composeStatus),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  /// 构建状态徽章
  Widget _buildStatusBadge(String? status) {
    if (status == null || status.isEmpty) {
      return StatusBadge.idle();
    }
    
    switch (status.toLowerCase()) {
      case 'running':
      case 'done':
        return StatusBadge.running();
      case 'stopped':
      case 'idle':
        return StatusBadge.stopped();
      case 'error':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.volcano.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'status_error'.tr,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.volcano,
            ),
          ),
        );
      default:
        return StatusBadge.idle();
    }
  }
}

