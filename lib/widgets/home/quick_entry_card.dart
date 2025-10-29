import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../models/project_model.dart';
import '../common/breathing_dot.dart';

/// 快速入口卡片（整合快速统计和快捷操作）
class QuickEntryCard extends StatelessWidget {
  final List<ProjectModel> projects;
  final int containerCount;
  final int certificateCount;
  final VoidCallback onNewApp;
  final VoidCallback onNewProject;
  final VoidCallback onViewContainers;

  const QuickEntryCard({
    super.key,
    required this.projects,
    required this.containerCount,
    required this.certificateCount,
    required this.onNewApp,
    required this.onNewProject,
    required this.onViewContainers,
  });

  /// 统计所有应用数量
  int get applicationCount {
    int count = 0;
    for (var project in projects) {
      if (project.environments != null) {
        for (var env in project.environments!) {
          count += env.applications?.length ?? 0;
        }
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.9),
            AppColors.geekblue.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题和状态
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.dashboard_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 8),
                  Text(
                    '快速入口',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.green.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  children: [
                    BreathingDot(
                      color: AppColors.green,
                      size: 5,
                    ),
                    SizedBox(width: 5),
                    Text(
                      '运行中',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // 快捷操作
          Row(
            children: [
              Expanded(
                child: _QuickActionButton(
                  label: '新建应用',
                  icon: Icons.add_circle_outline,
                  onTap: onNewApp,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionButton(
                  label: '新建项目',
                  icon: Icons.folder_outlined,
                  onTap: onNewProject,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionButton(
                  label: '查看容器',
                  icon: Icons.view_in_ar_outlined,
                  onTap: onViewContainers,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // 分割线
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.15),
          ),
          
          const SizedBox(height: 12),
          
          // 快速统计（一排四个）
          Row(
            children: [
              Expanded(
                child: _CompactStatItem(
                  label: '项目',
                  value: '${projects.length}',
                  icon: Icons.folder_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactStatItem(
                  label: '应用',
                  value: '$applicationCount',
                  icon: Icons.apps_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactStatItem(
                  label: '容器',
                  value: '$containerCount',
                  icon: Icons.widgets_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactStatItem(
                  label: '证书',
                  value: '$certificateCount',
                  icon: Icons.security_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 快捷操作按钮
class _QuickActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 紧凑型统计项（用于服务器卡片内）
class _CompactStatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _CompactStatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

