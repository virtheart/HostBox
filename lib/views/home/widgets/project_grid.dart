import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../models/project_model.dart';
import 'project_grid_item.dart';

/// 项目宫格组件
class ProjectGrid extends StatelessWidget {
  final List<ProjectModel> projects;
  final bool isLoading;
  final VoidCallback onViewAll;

  const ProjectGrid({
    super.key,
    required this.projects,
    required this.isLoading,
    required this.onViewAll,
  });

  /// 项目颜色列表 - 统一使用主题色
  static const projectColors = [
    AppColors.primary,
    AppColors.primary,
    AppColors.primary,
    AppColors.primary,
    AppColors.primary,
    AppColors.primary,
    AppColors.primary,
    AppColors.primary,
  ];

  /// 统计项目下的所有服务数量（应用+数据库）
  int _getTotalServiceCount(ProjectModel project) {
    int count = 0;
    if (project.environments != null) {
      for (var env in project.environments!) {
        // 应用和Compose
        count += env.applications?.length ?? 0;
        count += env.compose?.length ?? 0;
        // 数据库
        count += env.mysql?.length ?? 0;
        count += env.postgres?.length ?? 0;
        count += env.redis?.length ?? 0;
        count += env.mongo?.length ?? 0;
        count += env.mariadb?.length ?? 0;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 标题
        Text(
          'home_active_projects'.tr,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.getTextPrimary(context),
          ),
        ),
        const SizedBox(height: 12),
        // 显示真实的项目数据
        if (projects.isEmpty && !isLoading)
          Container(
            padding: const EdgeInsets.all(20),
            alignment: Alignment.center,
            child: Text(
              'home_no_projects'.tr,
              style: TextStyle(
                color: AppColors.getTextSecondary(context),
                fontSize: 14,
              ),
            ),
          )
        else
          // 宫格布局，最多显示 6 个项目 (3列2行)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, // 一排三个
              childAspectRatio: 0.95, // 宽高比
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: projects.length > 6 ? 6 : projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              final color = projectColors[index % projectColors.length];
              final serviceCount = _getTotalServiceCount(project);
              
              return ProjectGridItem(
                project: project,
                serviceCount: serviceCount,
                color: color,
                onTap: () {
                  // 跳转到项目详情页面
                  Get.toNamed('/project-detail', arguments: project.projectId);
                },
              );
            },
          ),
      ],
    );
  }
}

