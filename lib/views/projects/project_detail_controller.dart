import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/project_model.dart';
import '../../services/project_service.dart';
import '../../services/environment_service.dart';
import '../../config/app_colors.dart';

/// 项目详情控制器
class ProjectDetailController extends GetxController with GetSingleTickerProviderStateMixin {
  final _projectService = ProjectService();
  final _environmentService = EnvironmentService();

  // 项目数据（响应式）
  Rx<ProjectModel?> project = Rx<ProjectModel?>(null);
  
  // 动画控制器
  late AnimationController animationController;
  
  // 响应式状态
  final isLoading = true.obs;
  final selectedEnvironmentIndex = 0.obs;
  
  // 项目ID（从路由参数获取）
  late String projectId;
  
  @override
  void onInit() {
    super.onInit();
    
    // 从路由参数获取项目ID
    projectId = Get.arguments as String;
    
    // 初始化动画控制器
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void onReady() {
    super.onReady();
    // 页面渲染完成后加载项目详情
    loadProjectDetail();
  }
  
  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }

  /// 加载项目详情
  Future<void> loadProjectDetail() async {
    try {
      isLoading.value = true;
      final projectData = await _projectService.getProjectById(projectId);
      if (projectData != null) {
        project.value = projectData;
        // 数据加载完成后启动动画
        animationController.forward();
      } else {
        Get.snackbar(
          '错误',
          '无法加载项目详情',
          snackPosition: SnackPosition.TOP,
        );
        Get.back();
      }
    } catch (e) {
      debugPrint('加载项目详情失败: $e');
      Get.snackbar(
        '错误',
        '加载项目详情失败',
        snackPosition: SnackPosition.TOP,
      );
      Get.back();
    } finally {
      isLoading.value = false;
    }
  }

  /// 刷新项目详情
  Future<void> refreshProjectDetail() async {
    await loadProjectDetail();
  }
  
  /// 获取项目总服务数（应用 + Compose + 数据库）
  int get totalApps {
    if (project.value == null || 
        project.value!.environments == null || 
        project.value!.environments!.isEmpty) {
      return 0;
    }
    
    int count = 0;
    for (var env in project.value!.environments!) {
      count += env.totalServices;
    }
    return count;
  }
  
  /// 获取运行中的服务数（包括所有类型）
  int get runningApps {
    if (project.value == null || 
        project.value!.environments == null || 
        project.value!.environments!.isEmpty) {
      return 0;
    }
    
    int count = 0;
    for (var env in project.value!.environments!) {
      count += env.applications?.where((app) => app.applicationStatus == 'running' || app.applicationStatus == 'done').length ?? 0;
      count += env.compose?.where((comp) => comp.composeStatus == 'running' || comp.composeStatus == 'done').length ?? 0;
      count += env.mysql?.where((db) => db.applicationStatus == 'running' || db.applicationStatus == 'done').length ?? 0;
      count += env.postgres?.where((db) => db.applicationStatus == 'running' || db.applicationStatus == 'done').length ?? 0;
      count += env.redis?.where((db) => db.applicationStatus == 'running' || db.applicationStatus == 'done').length ?? 0;
      count += env.mongo?.where((db) => db.applicationStatus == 'running' || db.applicationStatus == 'done').length ?? 0;
      count += env.mariadb?.where((db) => db.applicationStatus == 'running' || db.applicationStatus == 'done').length ?? 0;
    }
    return count;
  }
  
  /// 获取已停止的服务数
  int get stoppedApps {
    if (project.value == null || 
        project.value!.environments == null || 
        project.value!.environments!.isEmpty) {
      return 0;
    }
    
    int count = 0;
    for (var env in project.value!.environments!) {
      count += env.applications?.where((app) => app.applicationStatus == 'idle').length ?? 0;
      count += env.compose?.where((comp) => comp.composeStatus == 'idle').length ?? 0;
      count += env.mysql?.where((db) => db.applicationStatus == 'idle').length ?? 0;
      count += env.postgres?.where((db) => db.applicationStatus == 'idle').length ?? 0;
      count += env.redis?.where((db) => db.applicationStatus == 'idle').length ?? 0;
      count += env.mongo?.where((db) => db.applicationStatus == 'idle').length ?? 0;
      count += env.mariadb?.where((db) => db.applicationStatus == 'idle').length ?? 0;
    }
    return count;
  }
  
  /// 获取异常的服务数
  int get errorApps {
    if (project.value == null || 
        project.value!.environments == null || 
        project.value!.environments!.isEmpty) {
      return 0;
    }
    
    int count = 0;
    for (var env in project.value!.environments!) {
      count += env.applications?.where((app) => app.applicationStatus == 'error').length ?? 0;
      count += env.compose?.where((comp) => comp.composeStatus == 'error').length ?? 0;
      count += env.mysql?.where((db) => db.applicationStatus == 'error').length ?? 0;
      count += env.postgres?.where((db) => db.applicationStatus == 'error').length ?? 0;
      count += env.redis?.where((db) => db.applicationStatus == 'error').length ?? 0;
      count += env.mongo?.where((db) => db.applicationStatus == 'error').length ?? 0;
      count += env.mariadb?.where((db) => db.applicationStatus == 'error').length ?? 0;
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
  
  /// 创建环境
  Future<void> createEnvironment(String name, String? description) async {
    try {
      final result = await _environmentService.createEnvironment(
        name: name,
        description: description,
        projectId: projectId,
      );
      
      if (result != null) {
        // 刷新项目详情以获取新环境
        await refreshProjectDetail();
        Get.snackbar(
          'common_success'.tr,
          '环境创建成功',
          snackPosition: SnackPosition.TOP,
        );
      } else {
        Get.snackbar(
          'common_error'.tr,
          '环境创建失败',
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      debugPrint('创建环境失败: $e');
      Get.snackbar(
        'common_error'.tr,
        '创建环境失败: $e',
        snackPosition: SnackPosition.TOP,
      );
    }
  }
  
  /// 处理操作菜单选择
  void handleAction(String action) {
    switch (action) {
      case 'application':
        _createApplication();
        break;
      case 'database':
        _showDatabaseTypeSelector();
        break;
      case 'compose':
        _createCompose();
        break;
      case 'template':
        _showTemplates();
        break;
      case 'ai':
        _openAIAssistant();
        break;
    }
  }
  
  /// 创建应用
  void _createApplication() {
    Get.snackbar(
      '提示',
      '创建应用功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }
  
  /// 显示数据库类型选择器
  void _showDatabaseTypeSelector() {
    Get.dialog(
      AlertDialog(
        title: const Text('选择数据库类型'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDatabaseTypeOption('MySQL', Icons.storage, AppColors.orange),
            _buildDatabaseTypeOption('PostgreSQL', Icons.storage, AppColors.geekblue),
            _buildDatabaseTypeOption('Redis', Icons.memory, AppColors.red),
            _buildDatabaseTypeOption('MongoDB', Icons.storage, AppColors.green),
            _buildDatabaseTypeOption('MariaDB', Icons.storage, AppColors.purple),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('取消', style: TextStyle(color: Colors.grey[600])),
          ),
        ],
      ),
    );
  }
  
  /// 构建数据库类型选项
  Widget _buildDatabaseTypeOption(String name, IconData icon, Color color) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(name),
      onTap: () {
        Get.back();
        Get.snackbar(
          '提示',
          '创建 $name 数据库功能即将推出',
          snackPosition: SnackPosition.TOP,
        );
      },
    );
  }
  
  /// 创建 Compose
  void _createCompose() {
    Get.snackbar(
      '提示',
      '创建 Compose 功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }
  
  /// 显示模板
  void _showTemplates() {
    Get.snackbar(
      '提示',
      '模板功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }
  
  /// 打开 AI 助手
  void _openAIAssistant() {
    Get.snackbar(
      '提示',
      'AI 助手功能即将推出',
      snackPosition: SnackPosition.TOP,
    );
  }
  
  /// 显示创建环境对话框
  void showCreateEnvironmentDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    
    Get.dialog(
      AlertDialog(
        title: const Text('创建环境'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: '环境名称',
                hintText: '例如: production, staging',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: '描述（可选）',
                hintText: '环境描述信息',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('取消', style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) {
                Get.snackbar(
                  'common_error'.tr,
                  '请输入环境名称',
                  snackPosition: SnackPosition.TOP,
                );
                return;
              }
              Get.back();
              createEnvironment(name, descController.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('创建'),
          ),
        ],
      ),
    );
  }
}
