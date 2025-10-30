import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/swarm_node_model.dart';
import '../../services/swarm_service.dart';

/// 监控页面控制器
class MonitorController extends GetxController with GetSingleTickerProviderStateMixin {
  final SwarmService _swarmService = SwarmService();

  // Tab 控制器
  late TabController tabController;

  // 当前 Tab 索引
  final RxInt currentTabIndex = 0.obs;

  // Swarm 节点列表
  final RxList<SwarmNodeModel> nodes = <SwarmNodeModel>[].obs;

  // 加载状态
  final RxBool isLoadingNodes = false.obs;

  // 是否有错误
  final RxBool hasError = false.obs;

  @override
  void onInit() {
    super.onInit();
    // 初始化 TabController
    tabController = TabController(length: 2, vsync: this);
    tabController.addListener(() {
      currentTabIndex.value = tabController.index;
    });
  }

  @override
  void onReady() {
    super.onReady();
    // 页面渲染完成后才加载数据
    loadSwarmNodes();
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }

  /// 加载 Swarm 节点列表
  Future<void> loadSwarmNodes() async {
    try {
      isLoadingNodes.value = true;
      hasError.value = false;

      // 从 Swarm API 获取节点
      final swarmNodes = await _swarmService.getNodes();
      nodes.value = swarmNodes;
    } catch (e) {
      hasError.value = true;
      Get.snackbar(
        'swarm_msg_loading_failed'.tr,
        e.toString(),
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoadingNodes.value = false;
    }
  }

  /// 刷新节点列表
  Future<void> refreshNodes() async {
    await loadSwarmNodes();
  }

  /// 获取节点详情
  Future<SwarmNodeModel?> getNodeDetails(String nodeId) async {
    return await _swarmService.getNodeInfo(nodeId);
  }

  /// 获取节点应用列表
  Future<List<NodeAppModel>> getNodeApps(String nodeId) async {
    return await _swarmService.getNodeApps(nodeId);
  }

  /// 统计数据
  int get totalNodes => nodes.length;
  int get managerNodes => nodes.where((n) => n.isManager).length;
  int get workerNodes => nodes.where((n) => n.isWorker).length;
  int get onlineNodes => nodes.where((n) => n.isOnline).length;
  
  /// 集群健康状态
  String get clusterHealthStatus {
    if (nodes.isEmpty) return 'swarm_msg_no_cluster';
    if (managerNodes == 0) return 'swarm_cluster_error';
    if (onlineNodes < totalNodes * 0.8) return 'swarm_cluster_warning';
    return 'swarm_cluster_healthy';
  }

  /// 切换 Tab 页面
  void changePage(int index) {
    currentTabIndex.value = index;
    tabController.animateTo(index);
  }
}

