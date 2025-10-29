import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../services/server_service.dart';
import '../../models/server_model.dart';

/// 容器列表页面
class ContainersPage extends StatefulWidget {
  final Color? gradientColor;
  
  const ContainersPage({
    super.key,
    this.gradientColor,
  });

  @override
  State<ContainersPage> createState() => _ContainersPageState();
}

class _ContainersPageState extends State<ContainersPage> with TickerProviderStateMixin {
  final ServerService _serverService = ServerService();
  List<DockerContainerModel> _containers = [];
  bool _isLoading = false;
  late AnimationController _animationController;
  late AnimationController _breathingController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    // 初始化呼吸灯动画（单向循环）
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();
    _loadContainers();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _breathingController.dispose();
    super.dispose();
  }

  Future<void> _loadContainers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final containers = await _serverService.getDockerContainers();
      if (mounted) {
        setState(() {
          _containers = containers;
        });
        _animationController.forward(from: 0);
      }
    } catch (e) {
      debugPrint('加载容器列表失败: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              (widget.gradientColor ?? AppColors.cyan).withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 页面标题
              _buildPageHeader(context),
              // 容器列表
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _loadContainers,
                        child: _containers.isEmpty
                            ? _buildEmptyState()
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: _containers.length,
                                itemBuilder: (context, index) {
                                  return _buildAnimatedContainerCard(_containers[index], index);
                                },
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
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
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '容器列表',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '共 ${_containers.length} 个容器',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 64,
            color: AppColors.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            '暂无容器',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedContainerCard(DockerContainerModel container, int index) {
    // 限制最多只对前5个卡片应用动画效果
    if (index >= 5) {
      return _buildContainerCard(container);
    }
    
    final delay = index * 0.15;
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        final progress = (_animationController.value - delay) / (1.0 - delay);
        final animationValue = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, 50 * (1 - animationValue)),
          child: Opacity(
            opacity: animationValue,
            child: child,
          ),
        );
      },
      child: _buildContainerCard(container),
    );
  }

  Widget _buildContainerCard(DockerContainerModel container) {
    final stateColor = _getStateColor(container.state);
    final stateText = _getStateText(container.state);
    final stateIcon = _getStateIcon(container.state);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('查看容器: ${container.name ?? "未知"}'),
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
            color: Colors.white,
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
                          container.name ?? '未知容器',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            // 使用呼吸灯效果显示运行中的容器
                            if (container.state?.toLowerCase() == 'running')
                              _buildBreathingDot(
                                color: stateColor,
                                size: 6,
                              )
                            else
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: stateColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            const SizedBox(width: 6),
                            Text(
                              stateText,
                              style: TextStyle(
                                fontSize: 13,
                                color: stateColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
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
              // 镜像信息
              if (container.image?.isNotEmpty ?? false) ...[
                Row(
                  children: [
                    Icon(Icons.apps, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _formatImageName(container.image!),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              // 端口信息
              if (container.ports?.isNotEmpty ?? false) ...[
                Row(
                  children: [
                    Icon(Icons.router, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        container.ports!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              // 状态详情
              if (container.status?.isNotEmpty ?? false) ...[
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        container.status!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              // 容器ID
              if (container.id?.isNotEmpty ?? false) ...[
                Row(
                  children: [
                    Icon(Icons.tag, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'ID: ${container.id!.substring(0, container.id!.length > 12 ? 12 : container.id!.length)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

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

  String _getStateText(String? state) {
    switch (state?.toLowerCase()) {
      case 'running':
        return '运行中';
      case 'paused':
        return '已暂停';
      case 'exited':
        return '已停止';
      case 'created':
        return '已创建';
      default:
        return state ?? '未知';
    }
  }

  String _formatImageName(String image) {
    // 如果镜像名称太长，只显示最后的部分（镜像名:标签）
    if (image.contains('/')) {
      final parts = image.split('/');
      return parts.last;
    }
    return image;
  }

  /// 构建呼吸灯效果的圆点
  Widget _buildBreathingDot({
    required Color color,
    double size = 6,
  }) {
    return AnimatedBuilder(
      animation: _breathingController,
      builder: (context, child) {
        // 动画值：0 -> 1（单向循环）
        final value = _breathingController.value;
        
        // 创建多个连续的波纹，确保无缝循环
        // 每个波纹扩散时间为半个周期，每隔1/3周期发射一个
        final waves = <Widget>[];
        
        for (int i = 0; i < 3; i++) {
          // 每个波纹的启动偏移量（每隔1/3发射一个）
          final offset = i * 0.33;
          // 计算当前波纹的进度（使用模运算处理循环）
          final adjustedValue = (value + offset) % 1.0;
          // 每个波纹扩散时间为半个周期，所以乘以2
          final progress = adjustedValue * 2;
          
          // 只显示进度在0-1之间的波纹（正在扩散的波纹）
          if (progress <= 1.0) {
            waves.add(
              _buildWaveCircle(
                size: size,
                progress: progress,
                color: color,
              ),
            );
          }
        }
        
        return SizedBox(
          width: size * 2.5,
          height: size * 2.5,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ...waves,
              // 中心实心圆点
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.5),
                      blurRadius: 2,
                      spreadRadius: 0.5,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 构建单个波纹圆圈
  Widget _buildWaveCircle({
    required double size,
    required double progress,
    required Color color,
  }) {
    // 从中心(1.0)扩散到外围(2.5)
    final scale = 1.0 + (1.5 * progress);
    // 透明度从0.6逐渐降到0
    final opacity = 0.6 * (1 - progress);
    
    return Transform.scale(
      scale: scale,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: opacity),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

