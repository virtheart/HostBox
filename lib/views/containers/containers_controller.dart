import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/server_service.dart';
import '../../models/server_model.dart';

/// Containers 页面控制器
class ContainersController extends GetxController with GetSingleTickerProviderStateMixin {
  final _serverService = ServerService();

  // 响应式状态
  final containers = <DockerContainerModel>[].obs;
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
    loadContainers();
  }

  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }

  /// 加载容器列表
  Future<void> loadContainers() async {
    try {
      isLoading.value = true;
      final containersList = await _serverService.getDockerContainers();
      containers.value = containersList;
      animationController.forward(from: 0);
    } catch (e) {
      debugPrint('加载容器列表失败: $e');
    } finally {
      isLoading.value = false;
    }
  }
}

