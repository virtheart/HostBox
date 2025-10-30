import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../services/application_service.dart';
import '../../services/database_service.dart';
import '../../services/settings_service.dart';
import '../../services/service_detail_api.dart';
import '../../services/api_client.dart';

/// 服务详情控制器
class ServiceDetailController extends GetxController {
  final ApplicationService _applicationService = Get.find();
  final DatabaseService _databaseService = Get.find();
  final SettingsService _settingsService = Get.find();
  late final ServiceDetailApi _serviceDetailApi;

  // 路由参数
  late String serviceId;
  late String serviceType; // application, mysql, postgres, redis, mongo, mariadb, compose

  // 响应式数据
  final isLoading = true.obs;
  final serviceData = Rx<Map<String, dynamic>?>(null);
  final currentTabIndex = 0.obs;
  final serverIp = ''.obs; // 服务器 IP 地址
  
  // Tab 数据加载状态
  final tabLoadingStates = <int, bool>{}.obs;
  final tabDataCache = <int, Map<String, dynamic>>{}.obs;
  
  // 容器信息
  final containerData = Rx<List<Map<String, dynamic>>>([]);
  
  // Git Providers 信息
  final githubProviders = Rx<List<Map<String, dynamic>>>([]);
  final gitlabProviders = Rx<List<Map<String, dynamic>>>([]);
  final bitbucketProviders = Rx<List<Map<String, dynamic>>>([]);
  final giteaProviders = Rx<List<Map<String, dynamic>>>([]);
  
  // 域名验证状态
  // key: domainId, value: {isValidating: bool, isValid: bool?, error: String?}
  final domainValidationStates = <String, Map<String, dynamic>>{}.obs;

  // Provider 表单数据
  final selectedProvider = 'docker'.obs;
  final dockerImageController = TextEditingController();
  final registryUrlController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final isPasswordVisible = false.obs;
  
  // Drop Provider 表单数据
  final buildPathController = TextEditingController();
  
  // Git Provider 表单数据
  final repositoryUrlController = TextEditingController();
  final branchController = TextEditingController();
  final watchPathsController = TextEditingController();
  final enableSubmodules = false.obs;

  // Build Type 表单数据
  final selectedBuildType = 'nixpacks'.obs;
  final publishDirectoryController = TextEditingController();
  
  // Dockerfile 特定字段
  final dockerFileController = TextEditingController();
  final dockerContextPathController = TextEditingController();
  final dockerBuildStageController = TextEditingController();
  
  // Railpack 特定字段
  final railpackVersionController = TextEditingController();
  
  // Heroku Buildpacks 特定字段
  final herokuVersionController = TextEditingController();
  
  // Static 特定字段
  final isSinglePageApplication = false.obs;

  // 数据库凭证表单数据
  final externalPortController = TextEditingController();
  final isInternalPasswordVisible = false.obs;
  final isInternalConnectionUrlVisible = false.obs;
  
  // Environment 表单数据
  final environmentVariables = ''.obs;
  
  // Preview Deployment 表单数据
  final previewWildcardController = TextEditingController();
  final previewPathController = TextEditingController();
  final previewPortController = TextEditingController();
  final previewLimitController = TextEditingController();
  final previewLabelInputController = TextEditingController();
  final previewLabels = <String>[].obs;
  final previewHttps = false.obs;
  final isPreviewDeploymentsActive = false.obs;
  final previewRequireCollaboratorPermissions = true.obs;
  final previewEnv = ''.obs;
  
  // Monitoring 监控数据
  final monitoringData = Rx<Map<String, dynamic>?>(null);
  final isMonitoringLoading = false.obs;
  Timer? _monitoringTimer;

  // Tab 列表（根据服务类型动态生成）
  List<String> get tabs {
    if (serviceType == 'application') {
      return [
        'General',
        'Environment',
        'Domains',
        'Deployments',
        'Preview Deployments',
        'Schedules',
        'Volume Backups',
        'Logs',
        'Monitoring',
        'Advanced',
      ];
    } else if (serviceType == 'compose') {
      return [
        'General',
        'Environment',
        'Domains',
        'Deployments',
        'Logs',
        'Monitoring',
        'Advanced',
      ];
    } else {
      // 数据库类型
      return [
        'General',
        'Environment',
        'Logs',
        'Monitoring',
        'Advanced',
      ];
    }
  }

  @override
  void onInit() {
    super.onInit();
    // 从路由参数获取服务信息
    final args = Get.arguments as Map<String, dynamic>;
    serviceId = args['serviceId'] as String;
    serviceType = args['serviceType'] as String;
    
    // 初始化 API 服务
    final apiClient = Get.find<ApiClient>();
    _serviceDetailApi = ServiceDetailApi(apiClient);
  }

  @override
  void onReady() {
    super.onReady();
    loadServiceDetail();
  }
  
  /// Tab 切换时加载数据
  Future<void> onTabChanged(int index) async {
    currentTabIndex.value = index;
    
    // 如果已经加载过，直接返回
    if (tabDataCache.containsKey(index)) {
      return;
    }
    
    // 根据 Tab 索引和服务类型加载对应数据
    await loadTabData(index);
  }

  /// 加载服务详情
  Future<void> loadServiceDetail() async {
    try {
      isLoading.value = true;

      Map<String, dynamic>? data;
      
      switch (serviceType) {
        case 'application':
          data = await _applicationService.getApplicationById(serviceId);
          break;
        case 'mysql':
          data = await _databaseService.getMysqlById(serviceId);
          break;
        case 'postgres':
          data = await _databaseService.getPostgresById(serviceId);
          break;
        case 'redis':
          data = await _databaseService.getRedisById(serviceId);
          break;
        case 'mongo':
          data = await _databaseService.getMongoById(serviceId);
          break;
        case 'mariadb':
          data = await _databaseService.getMariadbById(serviceId);
          break;
        case 'compose':
          // TODO: 实现 compose 服务详情
          break;
        default:
      }

      serviceData.value = data;
      
      // 获取服务器 IP 地址（通过 settings.getIp 接口）
      serverIp.value = await _settingsService.getServerIp();
      
      // 初始化表单数据
      if (data != null) {
        if (serviceType == 'application') {
          selectedProvider.value = data['sourceType'] ?? 'docker';
          dockerImageController.text = data['dockerImage'] ?? '';
          selectedBuildType.value = data['buildType'] ?? 'nixpacks';
          publishDirectoryController.text = data['publishDirectory'] ?? '';
          // 初始化环境变量
          environmentVariables.value = data['env'] as String? ?? '';
          // 初始化 Preview Deployment 数据
          previewWildcardController.text = data['previewWildcard'] ?? '';
          previewPathController.text = data['previewPath'] ?? '/';
          previewPortController.text = data['previewPort']?.toString() ?? '3000';
          previewLimitController.text = data['previewLimit']?.toString() ?? '3';
          previewHttps.value = data['previewHttps'] ?? false;
          isPreviewDeploymentsActive.value = data['isPreviewDeploymentsActive'] ?? false;
          previewRequireCollaboratorPermissions.value = data['previewRequireCollaboratorPermissions'] ?? true;
          previewEnv.value = data['previewEnv'] as String? ?? '';
          // 初始化 Preview Labels
          if (data['previewLabels'] != null && data['previewLabels'] is String) {
            final labelsStr = data['previewLabels'] as String;
            if (labelsStr.isNotEmpty) {
              previewLabels.value = labelsStr.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
            }
          }
        } else if (isDatabaseService) {
          externalPortController.text = data['externalPort']?.toString() ?? '';
        }
      }
    } catch (e) {
      Get.snackbar(
        '错误',
        '加载服务详情失败',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    dockerImageController.dispose();
    registryUrlController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    buildPathController.dispose();
    repositoryUrlController.dispose();
    branchController.dispose();
    watchPathsController.dispose();
    publishDirectoryController.dispose();
    dockerFileController.dispose();
    dockerContextPathController.dispose();
    dockerBuildStageController.dispose();
    railpackVersionController.dispose();
    herokuVersionController.dispose();
    externalPortController.dispose();
    previewWildcardController.dispose();
    previewPathController.dispose();
    previewPortController.dispose();
    previewLimitController.dispose();
    previewLabelInputController.dispose();
    // 停止监控轮询
    stopMonitoringPolling();
    super.onClose();
  }

  /// 刷新服务详情
  Future<void> refreshServiceDetail() async {
    await loadServiceDetail();
  }
  
  /// 根据 Tab 索引加载对应数据
  Future<void> loadTabData(int tabIndex) async {
    try {
      tabLoadingStates[tabIndex] = true;
      tabLoadingStates.refresh();
      
      final tabName = tabs[tabIndex];
      Map<String, dynamic> data = {};
      
      switch (tabName) {
        case 'General':
          // General Tab 使用已加载的 serviceData，无需额外请求
          data = serviceData.value ?? {};
          // 加载容器信息和 Git Providers
          if (appName.isNotEmpty) {
            await loadContainerInfo();
          }
          await loadGitProviders();
          break;
          
        case 'Environment':
          // Environment Tab 也使用 serviceData 中的 env 字段
          data = {'env': serviceData.value?['env'] ?? ''};
          break;
          
        case 'Domains':
          // 加载域名信息
          data = await loadDomains();
          break;
          
        case 'Deployments':
          // 加载部署历史
          data = await loadDeployments();
          break;
          
        case 'Preview Deployments':
          // 加载预览部署（仅应用类型）
          if (serviceType == 'application') {
            data = await loadPreviewDeployments();
          }
          break;
          
        case 'Schedules':
          // 加载计划任务
          data = await loadSchedules();
          break;
          
        case 'Volume Backups':
          // 加载卷备份
          data = await loadVolumeBackups();
          break;
          
        case 'Logs':
          // 日志 Tab 不需要预加载数据，使用 WebSocket 实时获取
          data = {'logPath': serviceData.value?['logPath']};
          break;
          
        case 'Monitoring':
          // 监控 Tab 使用实时数据，不需要预加载
          data = {'appName': appName};
          break;
          
        case 'Advanced':
          // 高级设置使用 serviceData
          data = serviceData.value ?? {};
          break;
      }
      
      tabDataCache[tabIndex] = data;
      tabDataCache.refresh();
      
    } catch (e) {
    } finally {
      tabLoadingStates[tabIndex] = false;
      tabLoadingStates.refresh();
    }
  }
  
  /// 加载容器信息
  Future<void> loadContainerInfo() async {
    try {
      final containers = await _serviceDetailApi.getContainersByAppNameMatch(
        appName: appName,
        appType: null,
        serverId: '',
      );
      containerData.value = containers;
    } catch (e) {
    }
  }
  
  /// 加载 Git Providers 信息
  Future<void> loadGitProviders() async {
    try {
      // 并行加载所有 Git Providers
      final results = await Future.wait([
        _serviceDetailApi.getGithubProviders(),
        _serviceDetailApi.getGitlabProviders(),
        _serviceDetailApi.getBitbucketProviders(),
        _serviceDetailApi.getGiteaProviders(),
      ]);
      
      githubProviders.value = results[0];
      gitlabProviders.value = results[1];
      bitbucketProviders.value = results[2];
      giteaProviders.value = results[3];
    } catch (e) {
    }
  }
  
  /// 加载域名信息
  Future<Map<String, dynamic>> loadDomains() async {
    try {
      List<Map<String, dynamic>> domains = [];
      
      if (serviceType == 'application') {
        domains = await _serviceDetailApi.getDomainsByApplicationId(serviceId);
      } else if (serviceType == 'compose') {
        domains = await _serviceDetailApi.getDomainsByComposeId(serviceId);
      }
      
      // 初始化域名验证状态
      for (var domain in domains) {
        final domainId = domain['domainId'] ?? domain['id'];
        if (domainId != null) {
          domainValidationStates[domainId] = {
            'isValidating': false,
            'isValid': null,
            'error': null,
          };
        }
      }
      
      return {'domains': domains};
    } catch (e) {
      return {'domains': []};
    }
  }
  
  /// 验证域名解析
  Future<void> validateDomainDNS(String domainId, String domainHost) async {
    try {
      // 设置验证中状态
      domainValidationStates[domainId] = {
        'isValidating': true,
        'isValid': null,
        'error': null,
      };
      domainValidationStates.refresh();
      // 调用验证接口
      final result = await _serviceDetailApi.validateDomain(
        domain: domainHost,
      );
      
      if (result != null) {
        // 验证成功
        domainValidationStates[domainId] = {
          'isValidating': false,
          'isValid': true,
          'error': null,
        };
      } else {
        // 验证失败
        domainValidationStates[domainId] = {
          'isValidating': false,
          'isValid': false,
          'error': 'Validation failed',
        };
      }
    } catch (e) {
      domainValidationStates[domainId] = {
        'isValidating': false,
        'isValid': false,
        'error': e.toString(),
      };
    } finally {
      domainValidationStates.refresh();
    }
  }
  
  /// 加载部署历史
  Future<Map<String, dynamic>> loadDeployments() async {
    try {
      List<Map<String, dynamic>> deployments = [];
      
      if (serviceType == 'application') {
        deployments = await _serviceDetailApi.getDeploymentsByApplication(serviceId);
      } else if (serviceType == 'compose') {
        deployments = await _serviceDetailApi.getDeploymentsByCompose(serviceId);
      }
      
      return {'deployments': deployments};
    } catch (e) {
      return {'deployments': []};
    }
  }
  
  /// 加载预览部署
  Future<Map<String, dynamic>> loadPreviewDeployments() async {
    try {
      final previewDeployments = await _serviceDetailApi.getPreviewDeployments(serviceId);
      return {'previewDeployments': previewDeployments};
    } catch (e) {
      return {'previewDeployments': []};
    }
  }
  
  /// 加载计划任务
  Future<Map<String, dynamic>> loadSchedules() async {
    try {
      String scheduleType = 'application';
      
      if (serviceType == 'application') {
        scheduleType = 'application';
      } else if (serviceType == 'compose') {
        scheduleType = 'compose';
      } else {
        // 数据库类型也使用 application type
        scheduleType = 'application';
      }
      
      final schedules = await _serviceDetailApi.getSchedules(
        id: serviceId,
        scheduleType: scheduleType,
      );
      
      return {'schedules': schedules};
    } catch (e) {
      return {'schedules': []};
    }
  }
  
  /// 加载卷备份
  Future<Map<String, dynamic>> loadVolumeBackups() async {
    try {
      final volumeBackups = await _serviceDetailApi.getVolumeBackups(
        id: serviceId,
        volumeBackupType: serviceType,
      );
      
      return {'volumeBackups': volumeBackups};
    } catch (e) {
      return {'volumeBackups': []};
    }
  }

  /// 切换 Tab
  void changeTab(int index) {
    currentTabIndex.value = index;
  }

  /// 处理菜单操作
  void handleMenuAction(String action) {
    switch (action) {
      case 'start':
        _startService();
        break;
      case 'stop':
        _stopService();
        break;
      case 'restart':
        _restartService();
        break;
      case 'deploy':
        _deployService();
        break;
      case 'delete':
        _deleteService();
        break;
      default:
        Get.snackbar(
          '提示',
          '$action 功能即将推出',
          snackPosition: SnackPosition.TOP,
        );
    }
  }

  /// 启动服务
  Future<void> _startService() async {
    Get.snackbar(
      '提示',
      '启动服务功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }

  /// 停止服务
  Future<void> _stopService() async {
    Get.snackbar(
      '提示',
      '停止服务功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }

  /// 重启服务
  Future<void> _restartService() async {
    Get.snackbar(
      '提示',
      '重启服务功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }

  /// 部署服务
  Future<void> _deployService() async {
    Get.snackbar(
      '提示',
      '部署服务功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }

  /// 删除服务
  Future<void> _deleteService() async {
    Get.snackbar(
      '提示',
      '删除服务功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }

  /// 获取服务名称
  String get serviceName {
    if (serviceData.value == null) return '';
    return serviceData.value!['name'] as String? ?? 'Unknown';
  }

  /// 获取服务 appName
  String get appName {
    if (serviceData.value == null) return '';
    return serviceData.value!['appName'] as String? ?? '';
  }

  /// 获取服务状态
  String get status {
    if (serviceData.value == null) return '';
    final status = serviceData.value!['applicationStatus'] as String? ?? '';
    return _formatStatus(status);
  }

  /// 格式化状态
  String _formatStatus(String status) {
    switch (status.toLowerCase()) {
      case 'running':
      case 'done':
        return '运行中';
      case 'idle':
        return '空闲';
      case 'error':
        return '错误';
      default:
        return status;
    }
  }

  /// 获取状态颜色
  Color get statusColor {
    if (serviceData.value == null) return AppColors.textSecondary;
    final status = serviceData.value!['applicationStatus'] as String? ?? '';
    
    switch (status.toLowerCase()) {
      case 'running':
      case 'done':
        return AppColors.green;
      case 'idle':
        return AppColors.orange;
      case 'error':
        return AppColors.red;
      default:
        return AppColors.textSecondary;
    }
  }

  /// 获取服务图标
  IconData get serviceIcon {
    switch (serviceType) {
      case 'application':
        return Icons.apps;
      case 'mysql':
      case 'mariadb':
        return Icons.storage;
      case 'postgres':
        return Icons.storage;
      case 'redis':
        return Icons.flash_on;
      case 'mongo':
        return Icons.storage;
      case 'compose':
        return Icons.widgets;
      default:
        return Icons.dns;
    }
  }

  /// 获取服务颜色
  Color get serviceColor {
    switch (serviceType) {
      case 'application':
        return AppColors.primary;
      case 'mysql':
        return AppColors.geekblue;
      case 'postgres':
        return AppColors.geekblue;
      case 'redis':
        return AppColors.red;
      case 'mongo':
        return AppColors.green;
      case 'mariadb':
        return AppColors.geekblue;
      case 'compose':
        return AppColors.purple;
      default:
        return AppColors.textSecondary;
    }
  }

  /// 获取服务渐变色
  Gradient get serviceGradient {
    final color = serviceColor;
    return LinearGradient(
      colors: [color, color.withValues(alpha: 0.7)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  /// 获取服务类型显示名称
  String get serviceTypeDisplay {
    switch (serviceType) {
      case 'application':
        return 'Application';
      case 'mysql':
        return 'MySQL';
      case 'postgres':
        return 'PostgreSQL';
      case 'redis':
        return 'Redis';
      case 'mongo':
        return 'MongoDB';
      case 'mariadb':
        return 'MariaDB';
      case 'compose':
        return 'Compose';
      default:
        return serviceType;
    }
  }

  /// 是否是数据库服务
  bool get isDatabaseService {
    return ['mysql', 'postgres', 'redis', 'mongo', 'mariadb'].contains(serviceType);
  }

  /// 是否有资源配置
  bool get hasResourceConfig {
    if (serviceData.value == null) return false;
    return serviceData.value!['memoryLimit'] != null ||
        serviceData.value!['cpuLimit'] != null ||
        serviceData.value!['memoryReservation'] != null ||
        serviceData.value!['cpuReservation'] != null;
  }

  /// 获取环境变量
  /// 更新环境变量
  void updateEnvironmentVariables(String value) {
    environmentVariables.value = value;
  }
  
  /// 保存环境变量
  Future<void> saveEnvironmentVariables() async {
    try {
      await _serviceDetailApi.saveEnvironment(
        applicationId: serviceId,
        env: environmentVariables.value,
        buildArgs: serviceData.value?['buildArgs'] as String? ?? '',
        buildSecrets: serviceData.value?['buildSecrets'] as String? ?? '',
      );
      
      // 更新本地数据
      if (serviceData.value != null) {
        serviceData.value = {
          ...serviceData.value!,
          'env': environmentVariables.value,
        };
      }
      
      Get.snackbar(
        'common_success'.tr,
        'environment_save_success'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'service_save_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red,
        colorText: Colors.white,
      );
    }
  }

  /// 导航到 Preview Deployment Settings 页面
  void navigateToPreviewSettings() {
    Get.toNamed('/preview-deployment-settings');
  }

  /// 添加 Preview Label
  void addPreviewLabel() {
    final label = previewLabelInputController.text.trim();
    if (label.isNotEmpty && !previewLabels.contains(label)) {
      previewLabels.add(label);
      previewLabelInputController.clear();
    }
  }

  /// 删除 Preview Label
  void removePreviewLabel(int index) {
    if (index >= 0 && index < previewLabels.length) {
      previewLabels.removeAt(index);
    }
  }

  /// 保存 Preview Deployment 设置
  Future<void> savePreviewSettings() async {
    try {
      final data = {
        'previewWildcard': previewWildcardController.text.trim(),
        'previewPath': previewPathController.text.trim(),
        'previewPort': int.tryParse(previewPortController.text) ?? 3000,
        'previewLimit': int.tryParse(previewLimitController.text) ?? 3,
        'previewLabels': previewLabels.join(','),
        'previewHttps': previewHttps.value,
        'isPreviewDeploymentsActive': isPreviewDeploymentsActive.value,
        'previewRequireCollaboratorPermissions': previewRequireCollaboratorPermissions.value,
        'previewEnv': previewEnv.value,
      };
      
      await _serviceDetailApi.updateApplication(serviceId, data);
      
      // 更新本地数据
      if (serviceData.value != null) {
        serviceData.value = {
          ...serviceData.value!,
          ...data,
        };
      }
      
      Get.back(); // 返回到上一页
      
      Get.snackbar(
        'common_success'.tr,
        'preview_save_success'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'service_save_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red,
        colorText: Colors.white,
      );
    }
  }

  /// 开始监控数据轮询（每3秒更新一次）
  void startMonitoringPolling() {
    // 如果已经在轮询，先停止
    stopMonitoringPolling();
    
    // 立即加载一次
    loadMonitoringData();
    
    // 设置定时器，每3秒更新一次
    _monitoringTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => loadMonitoringData(),
    );
  }

  /// 停止监控数据轮询
  void stopMonitoringPolling() {
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
  }

  /// 加载监控数据
  Future<void> loadMonitoringData() async {
    if (serviceType != 'application') return;
    
    try {
      isMonitoringLoading.value = true;
      final data = await _serviceDetailApi.readAppMonitoring(serviceId);
      monitoringData.value = data;
    } catch (e) {
      // 静默处理错误，避免频繁提示
    } finally {
      isMonitoringLoading.value = false;
    }
  }

  /// 获取菜单操作列表
  List<PopupMenuEntry<String>> getMenuActions() {
    final data = serviceData.value;
    if (data == null) return [];

    final status = data['applicationStatus'] as String? ?? '';
    final isRunning = status.toLowerCase() == 'running' || status.toLowerCase() == 'done';

    return [
      if (serviceType == 'application')
        PopupMenuItem(
          value: 'deploy',
          child: Row(
            children: [
              Icon(Icons.rocket_launch_outlined, size: 18, color: AppColors.primary),
              const SizedBox(width: 12),
              const Text('部署', style: TextStyle(fontSize: 14)),
            ],
          ),
        ),
      if (!isRunning)
        PopupMenuItem(
          value: 'start',
          child: Row(
            children: [
              Icon(Icons.play_arrow, size: 18, color: AppColors.green),
              const SizedBox(width: 12),
              const Text('启动', style: TextStyle(fontSize: 14)),
            ],
          ),
        ),
      if (isRunning)
        PopupMenuItem(
          value: 'stop',
          child: Row(
            children: [
              Icon(Icons.stop, size: 18, color: AppColors.red),
              const SizedBox(width: 12),
              const Text('停止', style: TextStyle(fontSize: 14)),
            ],
          ),
        ),
      if (isRunning)
        PopupMenuItem(
          value: 'restart',
          child: Row(
            children: [
              Icon(Icons.restart_alt, size: 18, color: AppColors.orange),
              const SizedBox(width: 12),
              const Text('重启', style: TextStyle(fontSize: 14)),
            ],
          ),
        ),
      const PopupMenuDivider(),
      PopupMenuItem(
        value: 'delete',
        child: Row(
          children: [
            const Icon(Icons.delete_outline, size: 18, color: AppColors.red),
            const SizedBox(width: 12),
            const Text('删除', style: TextStyle(fontSize: 14, color: AppColors.red)),
          ],
        ),
      ),
    ];
  }

  /// 获取 General 信息
  List<Widget> getGeneralInfo() {
    final data = serviceData.value;
    if (data == null) return [];

    final List<Widget> widgets = [];

    // 基本信息
    if (data['description'] != null && (data['description'] as String).isNotEmpty) {
      widgets.add(_buildInfoRow('描述', data['description'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    // Docker 镜像
    if (data['dockerImage'] != null) {
      widgets.add(_buildInfoRow('Docker 镜像', data['dockerImage'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    // 创建时间
    if (data['createdAt'] != null) {
      final createdAt = DateTime.tryParse(data['createdAt'] as String);
      if (createdAt != null) {
        widgets.add(_buildInfoRow('创建时间', _formatDateTime(createdAt)));
        widgets.add(const SizedBox(height: 12));
      }
    }

    // 副本数（Swarm 模式）
    if (data['replicas'] != null) {
      widgets.add(_buildInfoRow('副本数', '${data['replicas']}'));
      widgets.add(const SizedBox(height: 12));
    }

    // 端口（数据库）
    if (data['externalPort'] != null) {
      widgets.add(_buildInfoRow('外部端口', '${data['externalPort']}'));
      widgets.add(const SizedBox(height: 12));
    }

    if (widgets.isNotEmpty && widgets.last is SizedBox) {
      widgets.removeLast();
    }

    return widgets;
  }

  /// 获取资源配置
  List<Widget> getResourceConfig() {
    final data = serviceData.value;
    if (data == null) return [];

    final List<Widget> widgets = [];

    if (data['cpuLimit'] != null) {
      widgets.add(_buildInfoRow('CPU 限制', data['cpuLimit'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['cpuReservation'] != null) {
      widgets.add(_buildInfoRow('CPU 预留', data['cpuReservation'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['memoryLimit'] != null) {
      widgets.add(_buildInfoRow('内存限制', data['memoryLimit'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['memoryReservation'] != null) {
      widgets.add(_buildInfoRow('内存预留', data['memoryReservation'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (widgets.isNotEmpty && widgets.last is SizedBox) {
      widgets.removeLast();
    }

    return widgets;
  }

  /// 获取 Docker 配置（仅应用）
  List<Widget> getDockerConfig() {
    final data = serviceData.value;
    if (data == null || serviceType != 'application') return [];

    final List<Widget> widgets = [];

    if (data['sourceType'] != null) {
      widgets.add(_buildInfoRow('源类型', _formatSourceType(data['sourceType'] as String)));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['buildType'] != null) {
      widgets.add(_buildInfoRow('构建类型', _formatBuildType(data['buildType'] as String)));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['repository'] != null) {
      widgets.add(_buildInfoRow('仓库', data['repository'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['branch'] != null) {
      widgets.add(_buildInfoRow('分支', data['branch'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['buildPath'] != null) {
      widgets.add(_buildInfoRow('构建路径', data['buildPath'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (widgets.isNotEmpty && widgets.last is SizedBox) {
      widgets.removeLast();
    }

    return widgets;
  }

  /// 获取数据库配置
  List<Widget> getDatabaseConfig() {
    final data = serviceData.value;
    if (data == null || !isDatabaseService) return [];

    final List<Widget> widgets = [];

    if (data['databaseName'] != null) {
      widgets.add(_buildInfoRow('数据库名', data['databaseName'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['databaseUser'] != null) {
      widgets.add(_buildInfoRow('用户名', data['databaseUser'] as String));
      widgets.add(const SizedBox(height: 12));
    }

    if (data['databasePassword'] != null) {
      widgets.add(_buildInfoRow('密码', '••••••••', isPassword: true));
      widgets.add(const SizedBox(height: 12));
    }

    if (serviceType != 'redis' && data['databaseRootPassword'] != null) {
      widgets.add(_buildInfoRow('Root 密码', '••••••••', isPassword: true));
      widgets.add(const SizedBox(height: 12));
    }

    if (widgets.isNotEmpty && widgets.last is SizedBox) {
      widgets.removeLast();
    }

    return widgets;
  }

  /// 获取高级配置
  List<Widget> getAdvancedConfig() {
    final data = serviceData.value;
    if (data == null) return [];

    final List<Widget> widgets = [];

    // Command
    if (data['command'] != null && (data['command'] as String).isNotEmpty) {
      widgets.add(_buildCodeCard('Command', data['command'] as String));
      widgets.add(const SizedBox(height: 16));
    }

    // Build Args（应用）
    if (serviceType == 'application' && data['buildArgs'] != null && (data['buildArgs'] as String).isNotEmpty) {
      widgets.add(_buildCodeCard('Build Args', data['buildArgs'] as String));
      widgets.add(const SizedBox(height: 16));
    }

    // Dockerfile（应用）
    if (serviceType == 'application' && data['dockerfile'] != null && (data['dockerfile'] as String).isNotEmpty) {
      widgets.add(_buildCodeCard('Dockerfile', data['dockerfile'] as String));
      widgets.add(const SizedBox(height: 16));
    }

    return widgets;
  }

  /// 构建信息行
  Widget _buildInfoRow(String label, String value, {bool isPassword = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  /// 构建代码卡片
  Widget _buildCodeCard(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.textSecondary.withValues(alpha: 0.1),
            ),
          ),
          child: SelectableText(
            content,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFD4D4D4),
              fontFamily: 'monospace',
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  /// 格式化源类型
  String _formatSourceType(String sourceType) {
    switch (sourceType) {
      case 'github':
        return 'GitHub';
      case 'gitlab':
        return 'GitLab';
      case 'bitbucket':
        return 'Bitbucket';
      case 'gitea':
        return 'Gitea';
      case 'git':
        return 'Git';
      case 'docker':
        return 'Docker';
      default:
        return sourceType;
    }
  }

  /// 格式化构建类型
  String _formatBuildType(String buildType) {
    switch (buildType) {
      case 'dockerfile':
        return 'Dockerfile';
      case 'nixpacks':
        return 'Nixpacks';
      case 'paketo_buildpacks':
        return 'Paketo Buildpacks';
      case 'heroku_buildpacks':
        return 'Heroku Buildpacks';
      default:
        return buildType;
    }
  }

  /// 格式化日期时间
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  /// 保存 Provider 配置
  Future<void> saveProviderConfig() async {
    try {
      // TODO: 调用 API 保存配置
      
      Get.snackbar(
        'common_success'.tr,
        'service_provider_save_success'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.green.withValues(alpha: 0.1),
        colorText: AppColors.green,
      );
      
      await refreshServiceDetail();
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'service_save_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
    }
  }

  /// 保存 Build Type 配置
  Future<void> saveBuildTypeConfig() async {
    try {
      // TODO: 调用 API 保存配置
      
      Get.snackbar(
        'common_success'.tr,
        'service_build_type_save_success'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.green.withValues(alpha: 0.1),
        colorText: AppColors.green,
      );
      
      await refreshServiceDetail();
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'service_save_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
    }
  }

  /// 切换密码可见性
  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  /// 切换内部密码可见性
  void toggleInternalPasswordVisibility() {
    isInternalPasswordVisible.value = !isInternalPasswordVisible.value;
  }

  /// 切换内部连接 URL 可见性
  void toggleInternalConnectionUrlVisibility() {
    isInternalConnectionUrlVisible.value = !isInternalConnectionUrlVisible.value;
  }

  /// 获取数据库用户名
  String get databaseUser {
    final data = serviceData.value;
    if (data == null) return '';
    return data['databaseUser']?.toString() ?? data['username']?.toString() ?? 'default';
  }

  /// 获取数据库密码
  String get databasePassword {
    final data = serviceData.value;
    if (data == null) return '';
    return data['databasePassword']?.toString() ?? data['password']?.toString() ?? '';
  }

  /// 获取内部端口
  String get internalPort {
    final data = serviceData.value;
    if (data == null) return '';
    return data['internalPort']?.toString() ?? data['port']?.toString() ?? '';
  }

  /// 获取内部主机名
  String get internalHost {
    final data = serviceData.value;
    if (data == null) return '';
    return data['internalHost']?.toString() ?? serviceName;
  }

  /// 获取内部连接 URL
  String get internalConnectionUrl {
    final data = serviceData.value;
    if (data == null) return '';
    
    // 如果 API 直接返回了连接 URL
    if (data['connectionUrl'] != null) {
      return data['connectionUrl'] as String;
    }
    
    // 根据数据库类型构造连接 URL
    final user = databaseUser;
    final password = databasePassword;
    final host = internalHost;
    final port = internalPort;
    
    switch (serviceType) {
      case 'redis':
        return 'redis://:$password@$host:$port';
      case 'mysql':
      case 'mariadb':
        return 'mysql://$user:$password@$host:$port/${data['databaseName'] ?? ''}';
      case 'postgres':
        return 'postgresql://$user:$password@$host:$port/${data['databaseName'] ?? ''}';
      case 'mongo':
        return 'mongodb://$user:$password@$host:$port/${data['databaseName'] ?? ''}';
      default:
        return '';
    }
  }

  /// 保存数据库外部端口配置
  Future<void> saveDatabaseCredentials() async {
    try {
      // TODO: 调用 API 保存配置
      
      Get.snackbar(
        'common_success'.tr,
        'service_db_credentials_save_success'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.green.withValues(alpha: 0.1),
        colorText: AppColors.green,
      );
      
      await refreshServiceDetail();
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'service_save_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
    }
  }
}

