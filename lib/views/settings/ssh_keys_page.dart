import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import 'ssh_keys_controller.dart';

/// SSH 密钥管理页面
class SSHKeysPage extends StatelessWidget {
  const SSHKeysPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SSHKeysController());

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.getBackgroundGradient(context),
        ),
        child: Column(
          children: [
            AppBar(
              title: Text('settings_ssh_keys'.tr),
              backgroundColor: Colors.transparent,
              elevation: 0,
              actions: [
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => controller.showAddSSHKeyDialog(context),
                  tooltip: 'ssh_add_key'.tr,
                ),
              ],
            ),
            Expanded(
              child: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (controller.sshKeys.isEmpty) {
          return _buildEmptyState(controller, context);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.sshKeys.length,
          itemBuilder: (context, index) {
            final sshKey = controller.sshKeys[index];
            return _buildSSHKeyItem(context, sshKey, controller);
          },
        );
      }),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建空状态
  Widget _buildEmptyState(SSHKeysController controller, BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.getTextSecondary(context).withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.key,
                size: 64,
                color: AppColors.getTextSecondary(context).withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'ssh_empty_title'.tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.getTextPrimary(context),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'ssh_empty_desc'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.getTextSecondary(context).withValues(alpha: 0.7),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => controller.showAddSSHKeyDialog(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.add, size: 20),
              label: Text(
                'ssh_add_key'.tr,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建 SSH Key 项
  Widget _buildSSHKeyItem(BuildContext context, Map<String, dynamic> sshKey, SSHKeysController controller) {
    final name = sshKey['name'] ?? 'Unnamed Key';
    final description = sshKey['description'] ?? '';
    final publicKey = sshKey['publicKey'] ?? '';
    final createdAt = sshKey['createdAt'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.getBorder(context),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.key,
                    size: 20,
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.getTextPrimary(context),
                        ),
                      ),
                      if (description.isNotEmpty)
                        Text(
                          description,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.getTextSecondary(context).withValues(alpha: 0.7),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: AppColors.red,
                  ),
                  onPressed: () => controller.deleteSSHKey(sshKey['sshKeyId']),
                ),
              ],
            ),
            if (publicKey.isNotEmpty) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: publicKey));
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.getTextSecondary(context).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.getBorder(context),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          publicKey,
                          style: TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: AppColors.getTextPrimary(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.copy,
                        size: 16,
                        color: AppColors.getTextSecondary(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (createdAt.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${'ssh_created_at'.tr}: $createdAt',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.getTextSecondary(context).withValues(alpha: 0.6),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

