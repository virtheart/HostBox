import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../models/server_model.dart';
import '../../../widgets/common/index.dart';

/// 容器卡片组件
class ContainerCard extends StatelessWidget {
  final DockerContainerModel container;
  
  const ContainerCard({
    super.key,
    required this.container,
  });

  @override
  Widget build(BuildContext context) {
    final stateColor = _getStateColor(container.state);
    final stateText = _getStateText(container.state);
    final stateIcon = _getStateIcon(container.state);
    final isRunning = container.state?.toLowerCase() == 'running';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${'msg_view_container'.tr}: ${container.name ?? 'status_unknown'.tr}'),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.getSurface(context),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: stateColor.withValues(alpha: 0.1),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: stateColor.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 标题栏
              Row(
                children: [
                  // 状态图标
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: stateColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      stateIcon,
                      color: stateColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // 容器信息
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          container.name ?? 'msg_unknown_container'.tr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.getTextPrimary(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        // 使用 StatusBadge 组件
                        StatusBadge(
                          text: stateText,
                          color: stateColor,
                          useBreathing: isRunning,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // 分隔线
              Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      stateColor.withValues(alpha: 0.1),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // 容器详细信息
              _buildInfoRow(
                Icons.apps,
                _formatImageName(container.image ?? ''),
              ),
              if (container.ports?.isNotEmpty ?? false) ...[
                const SizedBox(height: 8),
                _buildInfoRow(Icons.router, container.ports!),
              ],
              if (container.status?.isNotEmpty ?? false) ...[
                const SizedBox(height: 8),
                _buildInfoRow(Icons.info_outline, container.status!),
              ],
              if (container.id?.isNotEmpty ?? false) ...[
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.tag,
                  'ID: ${container.id!.substring(0, container.id!.length > 12 ? 12 : container.id!.length)}',
                  monospace: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(IconData icon, String text, {bool monospace = false}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontFamily: monospace ? 'monospace' : null,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  /// 格式化镜像名称
  String _formatImageName(String image) {
    if (image.isEmpty) return 'msg_unknown_image'.tr;
    // 如果镜像名称太长，只显示最后的部分（镜像名:标签）
    if (image.contains('/')) {
      final parts = image.split('/');
      return parts.last;
    }
    return image;
  }

  /// 获取状态图标
  IconData _getStateIcon(String? state) {
    switch (state?.toLowerCase()) {
      case 'running':
        return Icons.play_circle_outline;
      case 'paused':
        return Icons.pause_circle_outline;
      case 'exited':
        return Icons.stop_circle_outlined;
      case 'created':
        return Icons.fiber_new_outlined;
      default:
        return Icons.help_outline;
    }
  }

  /// 获取状态颜色
  Color _getStateColor(String? state) {
    switch (state?.toLowerCase()) {
      case 'running':
        return AppColors.green;
      case 'paused':
        return AppColors.orange;
      case 'exited':
        return AppColors.textSecondary;
      case 'created':
        return AppColors.cyan;
      default:
        return AppColors.textSecondary;
    }
  }

  /// 获取状态文本
  String _getStateText(String? state) {
    switch (state?.toLowerCase()) {
      case 'running':
        return 'status_running'.tr;
      case 'paused':
        return 'status_paused'.tr;
      case 'exited':
        return 'status_stopped'.tr;
      case 'created':
        return 'status_created'.tr;
      default:
        return state ?? 'status_unknown'.tr;
    }
  }
}

