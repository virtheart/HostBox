import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../services/deployment_service.dart';
import '../../models/deployment_model.dart';
import '../../widgets/common/index.dart';
import 'widgets/deployment_card.dart';

/// 部署列表页面
class DeploymentsPage extends StatefulWidget {
  final Color? gradientColor;
  
  const DeploymentsPage({
    super.key,
    this.gradientColor,
  });

  @override
  State<DeploymentsPage> createState() => _DeploymentsPageState();
}

class _DeploymentsPageState extends State<DeploymentsPage> with SingleTickerProviderStateMixin {
  final DeploymentService _deploymentService = DeploymentService();
  List<DeploymentModel> _deployments = [];
  bool _isLoading = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _loadDeployments();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadDeployments() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final deployments = await _deploymentService.getRecentDeployments(limit: 50);
      if (mounted) {
        setState(() {
          _deployments = deployments;
        });
        _animationController.forward(from: 0);
      }
    } catch (e) {
      debugPrint('加载部署列表失败: $e');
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
              (widget.gradientColor ?? AppColors.purple).withValues(alpha: 0.1),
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
                title: 'deployments_title'.tr,
                subtitle: 'deployments_count'.trParams({'count': '${_deployments.length}'}),
              ),
              const SizedBox(height: 20),
              // 部署列表
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _loadDeployments,
                        child: _deployments.isEmpty
                            ? EmptyState(
                                icon: Icons.rocket_launch_outlined,
                                message: 'deployments_no_data'.tr,
                                description: 'deployments_no_data_desc'.tr,
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: _deployments.length,
                                itemBuilder: (context, index) {
                                  return AnimatedListItem(
                                    index: index,
                                    animation: _animationController,
                                    child: DeploymentCard(
                                      deployment: _deployments[index],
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
