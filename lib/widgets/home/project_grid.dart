import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../models/project_model.dart';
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

  /// 项目颜色列表
  static const projectColors = [
    AppColors.primary,
    AppColors.purple,
    AppColors.cyan,
    AppColors.green,
    AppColors.orange,
    AppColors.geekblue,
    AppColors.magenta,
    AppColors.volcano,
  ];

  /// 统计项目下的应用数量
  int _getAppCount(ProjectModel project) {
    int count = 0;
    if (project.environments != null) {
      for (var env in project.environments!) {
        count += env.applications?.length ?? 0;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'home_active_projects'.tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton(
              onPressed: onViewAll,
              child: Text(
                'view_all'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // 显示真实的项目数据
        if (projects.isEmpty && !isLoading)
          Container(
            padding: const EdgeInsets.all(20),
            alignment: Alignment.center,
            child: Text(
              'home_no_projects'.tr,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          )
        else
          // 宫格布局，最多显示 9 个项目
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, // 一排三个
              childAspectRatio: 0.95, // 宽高比
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: projects.length > 9 ? 9 : projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              final color = projectColors[index % projectColors.length];
              final appCount = _getAppCount(project);
              
              return ProjectGridItem(
                project: project,
                appCount: appCount,
                color: color,
                onTap: () {
                  // TODO: 跳转到项目详情
                },
              );
            },
          ),
      ],
    );
  }
}

