import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/deployment_service.dart';
import '../../models/deployment_model.dart';

/// Deployments 页面控制器
class DeploymentsController extends GetxController with GetSingleTickerProviderStateMixin {
  final _deploymentService = DeploymentService();

  // 响应式状态
  final deployments = <DeploymentModel>[].obs;
  final isLoading = false.obs;

  // 动画控制器
  late AnimationController animationController;

  @override
  void onInit() {
    super.onInit();
    
    // 初始化动画控制器
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void onReady() {
    super.onReady();
    // 页面渲染完成后才加载数据
    loadDeployments();
  }

  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }

  /// 加载部署列表
  Future<void> loadDeployments() async {
    try {
      isLoading.value = true;
      final deploymentsList = await _deploymentService.getRecentDeployments(limit: 50);
      deployments.value = deploymentsList;
      animationController.forward(from: 0);
    } catch (e) {
      debugPrint('加载部署列表失败: $e');
    } finally {
      isLoading.value = false;
    }
  }
}

