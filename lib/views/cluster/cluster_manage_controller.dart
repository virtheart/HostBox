import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../models/swarm_node_model.dart';
import '../../services/cluster_service.dart';

/// 集群管理控制器
class ClusterManageController extends GetxController {
  final ClusterService _clusterService = ClusterService();

  // 节点列表
  final RxList<SwarmNodeModel> nodes = <SwarmNodeModel>[].obs;
  
  // 加载状态
  final RxBool isLoadingNodes = false.obs;
  
  // 加入命令
  final RxString joinCommand = ''.obs;
  
  // Docker 版本
  final RxString dockerVersion = ''.obs;
  
  // 是否正在生成命令
  final RxBool isGenerating = false.obs;

  @override
  void onInit() {
    super.onInit();
  }

  @override
  void onReady() {
    super.onReady();
    // 页面渲染完成后才加载数据
    loadNodes();
  }

  /// 加载节点列表
  Future<void> loadNodes() async {
    try {
      isLoadingNodes.value = true;
      final clusterNodes = await _clusterService.getNodes();
      nodes.value = clusterNodes;
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'cluster_load_nodes_failed'.tr,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoadingNodes.value = false;
    }
  }

  /// 刷新节点列表
  Future<void> refreshNodes() async {
    await loadNodes();
  }

  /// 统计数据
  int get totalNodes => nodes.length;
  int get managerNodes => nodes.where((n) => n.isManager).length;
  int get workerNodes => nodes.where((n) => n.isWorker).length;
  int get onlineNodes => nodes.where((n) => n.isOnline).length;

  /// 生成 Worker 加入命令
  Future<void> generateWorkerCommand() async {
    try {
      isGenerating.value = true;
      joinCommand.value = '';

      final result = await _clusterService.addWorker(
        nodeIp: '',  // API 会自动生成
        joinToken: '',  // API 会自动生成
      );

      if (result != null) {
        joinCommand.value = result['command'] ?? '';
        dockerVersion.value = result['version'] ?? '';
        // 成功时不显示提示，直接展示命令
      } else {
        Get.snackbar(
          'common_error'.tr,
          'cluster_command_generate_failed'.tr,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      final errorMsg = e.toString();
      if (errorMsg.contains('404')) {
        Get.snackbar(
          'common_error'.tr,
          'cluster_api_not_available'.tr,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 4),
        );
      } else {
        Get.snackbar(
          'common_error'.tr,
          errorMsg,
          snackPosition: SnackPosition.TOP,
        );
      }
    } finally {
      isGenerating.value = false;
    }
  }

  /// 生成 Manager 加入命令
  Future<void> generateManagerCommand() async {
    try {
      isGenerating.value = true;
      joinCommand.value = '';

      final result = await _clusterService.addManager(
        nodeIp: '',  // API 会自动生成
        joinToken: '',  // API 会自动生成
      );

      if (result != null) {
        joinCommand.value = result['command'] ?? '';
        dockerVersion.value = result['version'] ?? '';
        // 成功时不显示提示，直接展示命令
      } else {
        Get.snackbar(
          'common_error'.tr,
          'cluster_command_generate_failed'.tr,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      final errorMsg = e.toString();
      if (errorMsg.contains('404')) {
        Get.snackbar(
          'common_error'.tr,
          'cluster_api_not_available'.tr,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 4),
        );
      } else {
        Get.snackbar(
          'common_error'.tr,
          errorMsg,
          snackPosition: SnackPosition.TOP,
        );
      }
    } finally {
      isGenerating.value = false;
    }
  }

  /// 复制命令
  void copyCommand() {
    if (joinCommand.value.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: joinCommand.value));
      Get.snackbar(
        'common_success'.tr,
        'cluster_command_copied'.tr,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );
    }
  }
}

