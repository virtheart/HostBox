import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import 'stat_card.dart';

/// 统计卡片行
class StatsRow extends StatelessWidget {
  final int projectCount;
  final int appCount;
  final int containerCount;

  const StatsRow({
    super.key,
    this.projectCount = 0,
    this.appCount = 0,
    this.containerCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: StatCard(
            label: '项目',
            value: '$projectCount',
            icon: Icons.folder_rounded,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatCard(
            label: '应用',
            value: '$appCount',
            icon: Icons.apps_rounded,
            color: AppColors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatCard(
            label: '容器',
            value: '$containerCount',
            icon: Icons.inventory_2_rounded,
            color: AppColors.purple,
          ),
        ),
      ],
    );
  }
}

