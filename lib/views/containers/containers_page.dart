import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../services/server_service.dart';
import '../../models/server_model.dart';
import '../../widgets/common/index.dart';
import 'widgets/container_card.dart';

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

class _ContainersPageState extends State<ContainersPage> with SingleTickerProviderStateMixin {
  final ServerService _serverService = ServerService();
  List<DockerContainerModel> _containers = [];
  bool _isLoading = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _loadContainers();
  }

  @override
  void dispose() {
    _animationController.dispose();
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
              // 页面头部
              PageHeader(
                title: 'containers_title'.tr,
                subtitle: 'containers_count'.trParams({'count': '${_containers.length}'}),
              ),
              // 容器列表
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _loadContainers,
                        child: _containers.isEmpty
                            ? EmptyState(
                                icon: Icons.inventory_2_outlined,
                                message: 'containers_no_data'.tr,
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: _containers.length,
                                itemBuilder: (context, index) {
                                  return AnimatedListItem(
                                    index: index,
                                    animation: _animationController,
                                    child: ContainerCard(
                                      container: _containers[index],
                                    ),
                                  );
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
}
