import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/project_model.dart';

/// 项目详情控制器
class ProjectDetailController extends GetxController with GetSingleTickerProviderStateMixin {
  // 项目数据
  late final ProjectModel project;
  
  // 动画控制器
  late AnimationController animationController;
  
  // 响应式状态
  final isLoading = false.obs;
  final selectedEnvironmentIndex = 0.obs;
  
  @override
  void onInit() {
    super.onInit();
    
    // 从路由参数获取项目数据
    project = Get.arguments as ProjectModel;
    
    // 初始化动画控制器
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    
    animationController.forward();
  }
  
  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }
  
  /// 获取项目总应用数
  int get totalApps {
    if (project.environments == null || project.environments!.isEmpty) return 0;
    
    int count = 0;
    for (var env in project.environments!) {
      count += (env.applications?.length ?? 0) + (env.compose?.length ?? 0);
    }
    return count;
  }
  
  /// 获取运行中的应用数
  int get runningApps {
    if (project.environments == null || project.environments!.isEmpty) return 0;
    
    int count = 0;
    for (var env in project.environments!) {
      count += env.applications?.where((app) => app.applicationStatus == 'running' || app.applicationStatus == 'done').length ?? 0;
      count += env.compose?.where((comp) => comp.composeStatus == 'running' || comp.composeStatus == 'done').length ?? 0;
    }
    return count;
  }
  
  /// 获取已停止的应用数
  int get stoppedApps {
    if (project.environments == null || project.environments!.isEmpty) return 0;
    
    int count = 0;
    for (var env in project.environments!) {
      count += env.applications?.where((app) => app.applicationStatus == 'idle').length ?? 0;
      count += env.compose?.where((comp) => comp.composeStatus == 'idle').length ?? 0;
    }
    return count;
  }
  
  /// 获取异常的应用数
  int get errorApps {
    if (project.environments == null || project.environments!.isEmpty) return 0;
    
    int count = 0;
    for (var env in project.environments!) {
      count += env.applications?.where((app) => app.applicationStatus == 'error').length ?? 0;
      count += env.compose?.where((comp) => comp.composeStatus == 'error').length ?? 0;
    }
    return count;
  }
  
  /// 切换环境
  void changeEnvironment(int index) {
    selectedEnvironmentIndex.value = index;
  }
  
  /// 查看应用详情
  void viewApp(ApplicationModel app) {
    // TODO: 跳转到应用详情页面
    Get.snackbar(
      'project_detail_view_app'.tr,
      app.name,
      snackPosition: SnackPosition.TOP,
    );
  }
  
  /// 查看Compose详情
  void viewCompose(ComposeModel compose) {
    // TODO: 跳转到Compose详情页面
    Get.snackbar(
      'project_detail_view_app'.tr,
      compose.name,
      snackPosition: SnackPosition.TOP,
    );
  }
}

