import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/project_service.dart';
import '../../models/project_model.dart';

/// Projects 页面控制器
class ProjectsController extends GetxController with GetSingleTickerProviderStateMixin {
  final _projectService = ProjectService();

  // 响应式状态
  final projects = <ProjectModel>[].obs;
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
    loadProjects();
  }

  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }

  /// 加载项目列表
  Future<void> loadProjects() async {
    try {
      isLoading.value = true;
      final projectsList = await _projectService.getAllProjects();
      projects.value = projectsList;
      animationController.forward(from: 0);
    } catch (e) {
      debugPrint('加载项目列表失败: $e');
    } finally {
      isLoading.value = false;
    }
  }
}

