import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../models/deployment_model.dart';
import 'deployment_item.dart';

/// 部署列表组件
class DeploymentList extends StatelessWidget {
  final List<DeploymentModel> deployments;
  final bool isLoading;
  final VoidCallback onViewAll;

  const DeploymentList({
    super.key,
    required this.deployments,
    required this.isLoading,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'home_recent_deployments'.tr,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.getTextPrimary(context),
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
        const SizedBox(height: 8),
        isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            : deployments.isEmpty
                ? const _EmptyState()
                : Column(
                    children: deployments.map((deployment) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: DeploymentItem(deployment: deployment),
                      );
                    }).toList(),
                  ),
      ],
    );
  }
}

/// 空状态组件
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 48,
              color: AppColors.getTextSecondary(context),
            ),
            const SizedBox(height: 12),
            Text(
              'home_no_deployments'.tr,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.getTextSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

