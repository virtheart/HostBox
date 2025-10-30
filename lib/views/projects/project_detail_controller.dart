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
    // 跳转到应用详情页面
    Get.toNamed('/service-detail', arguments: {
      'serviceId': app.applicationId,
      'serviceType': 'application',
    });
  }

  void viewDatabase(DatabaseServiceModel db, String dbType) {
    // 跳转到数据库详情页面
    final serviceType = dbType.toLowerCase();
    final serviceId = db.serviceId;
    
    if (serviceId.isEmpty) {
      Get.snackbar(
        '错误',
        '服务 ID 不存在',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
      return;
    }
    
    Get.toNamed('/service-detail', arguments: {
      'serviceId': serviceId,
      'serviceType': serviceType,
    });
  }

  /// 查看Compose详情
  void viewCompose(ComposeModel compose) {
    // TODO: 跳转到Compose详情页面
    Get.snackbar(
      '提示',
      'Compose 详情功能即将推出',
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
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.1),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 标题区域
                Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.storage,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '选择数据库',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '选择要创建的数据库类型',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // 数据库选项列表
              Column(
                children: [
                  _buildDatabaseTypeOption('MySQL', Icons.storage, AppColors.orange),
                  const SizedBox(height: 8),
                  _buildDatabaseTypeOption('PostgreSQL', Icons.storage, AppColors.geekblue),
                  const SizedBox(height: 8),
                  _buildDatabaseTypeOption('Redis', Icons.memory, AppColors.red),
                  const SizedBox(height: 8),
                  _buildDatabaseTypeOption('MongoDB', Icons.storage, AppColors.green),
                  const SizedBox(height: 8),
                  _buildDatabaseTypeOption('MariaDB', Icons.storage, AppColors.purple),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // 取消按钮
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Get.back(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: AppColors.background,
                  ),
                  child: const Text(
                    '取消',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
  
  /// 构建数据库类型选项
  Widget _buildDatabaseTypeOption(String name, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.transparent,
          width: 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Get.back();
            Get.snackbar(
              '提示',
              '创建 $name 数据库功能即将推出',
              snackPosition: SnackPosition.TOP,
              backgroundColor: color.withValues(alpha: 0.1),
              colorText: color,
              borderRadius: 12,
              margin: const EdgeInsets.all(16),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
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
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.1),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 标题区域
                Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.add_circle_outline,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '创建环境',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '为项目添加新的部署环境',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 28),
              
              // 环境名称输入
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '环境名称',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: '例如: production, staging',
                      hintStyle: TextStyle(
                        color: AppColors.textSecondary.withValues(alpha: 0.5),
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // 描述输入
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        '描述',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.textSecondary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '可选',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: '输入环境的描述信息...',
                      hintStyle: TextStyle(
                        color: AppColors.textSecondary.withValues(alpha: 0.5),
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 28),
              
              // 按钮区域
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Get.back(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        backgroundColor: AppColors.background,
                      ),
                      child: const Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          final name = nameController.text.trim();
                          if (name.isEmpty) {
                            Get.snackbar(
                              'common_error'.tr,
                              '请输入环境名称',
                              snackPosition: SnackPosition.TOP,
                              backgroundColor: AppColors.red.withValues(alpha: 0.1),
                              colorText: AppColors.red,
                              borderRadius: 12,
                              margin: const EdgeInsets.all(16),
                            );
                            return;
                          }
                          Get.back();
                          createEnvironment(name, descController.text.trim());
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '创建',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}
