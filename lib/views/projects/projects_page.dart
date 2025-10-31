import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../models/project_model.dart';
import 'projects_controller.dart';
import '../../widgets/common/index.dart';

/// 项目列表页面
class ProjectsPage extends GetView<ProjectsController> {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 确保控制器只初始化一次
    if (!Get.isRegistered<ProjectsController>()) {
      Get.put(ProjectsController());
    }
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withValues(alpha: 0.1),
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
              
              // 项目宫格
              Expanded(
                child: Obx(() => controller.isLoading.value
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: controller.loadProjects,
                        child: controller.projects.isEmpty
                            ? EmptyState(
                                icon: Icons.folder_outlined,
                                message: 'projects_no_data'.tr,
                                description: 'projects_no_data_desc'.tr,
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.only(
                                  left: 16,
                                  right: 16,
                                  bottom: 100, // 为底部导航栏留出空间
                                ),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2, // 一排两个
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 0.88, // 宽高比调整
                                ),
                                itemCount: controller.projects.length,
                                itemBuilder: (context, index) {
                                  return AnimatedListItem(
                                    index: index,
                                    animation: controller.animationController,
                                    maxAnimatedItems: 6,
                                    child: _buildProjectCard(controller.projects[index], index),
                                  );
                                },
                              ),
                      )),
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
          // 标题和统计
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'projects_title'.tr,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Obx(() => Text(
                    'projects_count'.trParams({'count': '${controller.projects.length}'}),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  )),
                ],
              ),
              // 添加项目按钮
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.geekblue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Get.snackbar(
                        'feature_in_development'.tr,
                        'projects_create_coming_soon'.tr,
                        snackPosition: SnackPosition.TOP,
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add, color: Colors.white, size: 20),
                          SizedBox(width: 4),
                          Text(
                            '新建',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  /// 构建项目卡片
  Widget _buildProjectCard(ProjectModel project, int index) {
    // 计算服务总数（包括应用、Compose和数据库）
    int runningServices = 0;
    int totalDatabases = 0;
    int totalApps = 0;
    
    if (project.environments != null) {
      for (var env in project.environments!) {
        // 应用和Compose
        final apps = env.applications ?? [];
        final composes = env.compose ?? [];
        totalApps += apps.length + composes.length;
        
        // 数据库
        final mysqlCount = env.mysql?.length ?? 0;
        final postgresCount = env.postgres?.length ?? 0;
        final redisCount = env.redis?.length ?? 0;
        final mongoCount = env.mongo?.length ?? 0;
        final mariadbCount = env.mariadb?.length ?? 0;
        totalDatabases += mysqlCount + postgresCount + redisCount + mongoCount + mariadbCount;
        
        // 运行中的服务
        runningServices += apps.where((app) => 
          app.applicationStatus == 'running' || app.applicationStatus == 'done'
        ).length;
        runningServices += composes.where((comp) => 
          comp.composeStatus == 'running' || comp.composeStatus == 'done'
        ).length;
      }
    }
    
    // 项目颜色
    final colors = [
      AppColors.primary,
      AppColors.green,
      AppColors.purple,
      AppColors.cyan,
      AppColors.orange,
      AppColors.geekblue,
      AppColors.magenta,
      AppColors.volcano,
    ];
    final color = colors[index % colors.length];
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Get.toNamed('/project-detail', arguments: project.projectId),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 顶部：项目图标和状态
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            color.withValues(alpha: 0.8),
                            color,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.folder_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    // 运行状态指示器
                    if (runningServices > 0)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.green,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.green.withValues(alpha: 0.5),
                              blurRadius: 4,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                
                const SizedBox(height: 14),
                
                // 项目信息
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 项目名称和描述
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            project.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (project.description != null && project.description!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              project.description!,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary.withValues(alpha: 0.8),
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                      
                      // 统计信息
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (totalApps > 0)
                            _buildStatChip(
                              Icons.apps,
                              '$totalApps',
                              color.withValues(alpha: 0.1),
                              color,
                            ),
                          if (totalDatabases > 0)
                            _buildStatChip(
                              Icons.storage,
                              '$totalDatabases',
                              AppColors.purple.withValues(alpha: 0.1),
                              AppColors.purple,
                            ),
                          if (runningServices > 0)
                            _buildStatChip(
                              Icons.play_circle,
                              '$runningServices',
                              AppColors.green.withValues(alpha: 0.1),
                              AppColors.green,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  /// 构建统计标签
  Widget _buildStatChip(IconData icon, String value, Color bgColor, Color fgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
