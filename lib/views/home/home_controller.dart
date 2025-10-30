import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/deployment_service.dart';
import '../../services/project_service.dart';
import '../../services/server_service.dart';
import '../../models/deployment_model.dart';
import '../../models/project_model.dart';
import '../../models/server_model.dart';

/// 首页控制器
/// 管理首页所有状态和业务逻辑
class HomeController extends GetxController with GetTickerProviderStateMixin {
  // Services
  final _deploymentService = DeploymentService();
  final _projectService = ProjectService();
  final _serverService = ServerService();

  // 响应式状态
  final recentDeployments = <DeploymentModel>[].obs;
  final projects = <ProjectModel>[].obs;
  final containerCount = 0.obs;
  final certificateCount = 0.obs;
  final isLoading = false.obs;

  // 定时器
  Timer? _statsTimer;
  Timer? _deploymentsTimer;
  Timer? _projectsTimer;

  // 动画控制器
  late AnimationController pageAnimationController;

  @override
  void onInit() {
    super.onInit();
    
    // 初始化页面进入动画
    pageAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void onReady() {
    super.onReady();
    
    // 页面渲染完成后才加载数据
    loadAllData();
    
    // 设置定时器
    _setupTimers();
    
    // 启动页面动画
    pageAnimationController.forward();
  }

  @override
  void onClose() {
    // 清理定时器
    _statsTimer?.cancel();
    _deploymentsTimer?.cancel();
    _projectsTimer?.cancel();
    
    // 清理动画控制器
    pageAnimationController.dispose();
    
    super.onClose();
  }

  /// 设置定时器
  void _setupTimers() {
    // 统计数据（容器、证书数量）- 每2分钟更新一次
    _statsTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => loadStatsData(),
    );

    // 最新部署 - 每1分钟更新一次
    _deploymentsTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => loadDeploymentsData(),
    );

    // 活跃项目 - 每1分钟更新一次
    _projectsTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => loadProjectsData(),
    );
  }

  /// 初始加载所有数据
  Future<void> loadAllData() async {
    isLoading.value = true;

    try {
      // 并行加载所有数据
      await Future.wait([
        loadStatsData(),
        loadDeploymentsData(),
        loadProjectsData(),
      ], eagerError: false);
    } catch (e) {
      debugPrint('加载数据失败: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// 手动刷新所有数据（用于下拉刷新）
  Future<void> refreshData() async {
    // 并行刷新所有数据
    await Future.wait([
      loadStatsData(),
      loadDeploymentsData(),
      loadProjectsData(),
    ], eagerError: false);
  }

  /// 加载统计数据（容器、证书数量）
  Future<void> loadStatsData() async {
    try {
      final results = await Future.wait([
        _serverService.getDockerContainers(),
        _serverService.getAllCertificates(),
      ], eagerError: false);
      
      containerCount.value = (results[0] as List<DockerContainerModel>).length;
      try {
        certificateCount.value = (results[1] as List).length;
      } catch (e) {
        debugPrint('获取证书数量失败: $e');
        certificateCount.value = 0;
      }
    } catch (e) {
      debugPrint('加载统计数据失败: $e');
    }
  }

  /// 加载部署数据
  Future<void> loadDeploymentsData() async {
    try {
      final deployments = await _deploymentService.getRecentDeployments(limit: 3);
      recentDeployments.value = deployments;
    } catch (e) {
      debugPrint('加载部署数据失败: $e');
    }
  }

  /// 加载项目数据
  /// 只加载至少有一个应用的项目，最多显示6个
  Future<void> loadProjectsData() async {
    try {
      final projectsList = await _projectService.getAllProjects();
      
      // 过滤至少有一个应用的项目
      final filteredProjects = projectsList.where((project) {
        if (project.environments == null || project.environments!.isEmpty) {
          return false;
        }
        
        int totalApps = 0;
        for (var env in project.environments!) {
          totalApps += (env.applications?.length ?? 0) + (env.compose?.length ?? 0);
        }
        
        return totalApps > 0;
      }).toList();
      
      // 最多显示6个项目
      projects.value = filteredProjects.take(6).toList();
    } catch (e) {
      debugPrint('加载项目数据失败: $e');
    }
  }
}

