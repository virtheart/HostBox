import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../widgets/common/index.dart';
import '../../models/project_model.dart';
import 'project_detail_controller.dart';

/// 项目详情页面
class ProjectDetailPage extends GetView<ProjectDetailController> {
  const ProjectDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 确保控制器只初始化一次
    if (!Get.isRegistered<ProjectDetailController>()) {
      Get.put(ProjectDetailController());
    }
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: Obx(() {
            // 加载中状态
            if (controller.isLoading.value) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              );
            }
            
            // 数据为空
            if (controller.project.value == null) {
              return const Center(
                child: Text('项目不存在'),
              );
            }
            
            // 正常显示内容
            return Column(
              children: [
                // 页面头部
                _buildHeader(),
                const SizedBox(height: 16),
                
                // 紧凑统计卡片
                _buildCompactStats(),
                const SizedBox(height: 20),
                
                // 环境选择器
                _buildEnvironmentSelector(),
                const SizedBox(height: 16),
                
                // 应用列表
                Expanded(
                  child: _buildAppList(),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
  
  /// 构建页面头部（单行布局）
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          // 返回按钮
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          
          // 项目标题和描述（居中）
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.project.value!.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (controller.project.value!.description != null && 
                    controller.project.value!.description!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    controller.project.value!.description!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          
          // 操作按钮
          _buildActionsButton(),
        ],
      ),
    );
  }
  
  /// 构建操作按钮
  Widget _buildActionsButton() {
    return PopupMenuButton<String>(
      offset: const Offset(0, 50),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.add,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 4),
            const Text(
              'Actions',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      itemBuilder: (context) => [
        _buildPopupMenuItem(
          value: 'application',
          icon: Icons.web,
          label: '创建应用',
          description: 'Application',
        ),
        _buildPopupMenuItem(
          value: 'database',
          icon: Icons.storage,
          label: '创建数据库',
          description: 'Database',
        ),
        _buildPopupMenuItem(
          value: 'compose',
          icon: Icons.layers,
          label: '创建 Compose',
          description: 'Compose',
        ),
        _buildPopupMenuItem(
          value: 'template',
          icon: Icons.dashboard_customize,
          label: '使用模板',
          description: 'Template',
        ),
        const PopupMenuDivider(),
        _buildPopupMenuItem(
          value: 'ai',
          icon: Icons.auto_awesome,
          label: 'AI 助手',
          description: 'AI Assistant',
          iconColor: AppColors.purple,
        ),
      ],
      onSelected: (value) => controller.handleAction(value),
    );
  }
  
  /// 构建弹出菜单项
  PopupMenuItem<String> _buildPopupMenuItem({
    required String value,
    required IconData icon,
    required String label,
    required String description,
    Color? iconColor,
  }) {
    return PopupMenuItem<String>(
      value: value,
      height: 56,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (iconColor ?? AppColors.primary).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 20,
              color: iconColor ?? AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  /// 构建紧凑统计卡片
  Widget _buildCompactStats() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey[200]!,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildCompactStatItem(
              Icons.apps,
              controller.totalApps.toString(),
              '总服务',
              AppColors.primary,
            ),
            _buildStatDivider(),
            _buildCompactStatItem(
              Icons.play_circle_outline,
              controller.runningApps.toString(),
              '运行中',
              AppColors.green,
            ),
            _buildStatDivider(),
            _buildCompactStatItem(
              Icons.stop_circle_outlined,
              controller.stoppedApps.toString(),
              '已停止',
              AppColors.textSecondary,
            ),
            if (controller.errorApps > 0) ...[
              _buildStatDivider(),
              _buildCompactStatItem(
                Icons.error_outline,
                controller.errorApps.toString(),
                '异常',
                AppColors.volcano,
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  /// 构建紧凑统计项
  Widget _buildCompactStatItem(IconData icon, String value, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: color,
        ),
        const SizedBox(width: 6),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[600],
                height: 1,
              ),
            ),
          ],
        ),
      ],
    );
  }
  
  /// 构建统计分隔线
  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 30,
      color: Colors.grey[200],
    );
  }
  
  /// 构建环境选择器
  Widget _buildEnvironmentSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'project_detail_environments'.tr,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              // 创建环境按钮
              InkWell(
                onTap: () => controller.showCreateEnvironmentDialog(),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '创建',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // 环境列表或空状态
          if (controller.project.value!.environments == null || 
              controller.project.value!.environments!.isEmpty)
            _buildEmptyEnvironments()
          else
            Obx(() => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(
                  controller.project.value!.environments!.length,
                  (index) {
                    final env = controller.project.value!.environments![index];
                    final isSelected = controller.selectedEnvironmentIndex.value == index;
                    
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => controller.changeEnvironment(index),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : AppColors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                env.name,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : AppColors.textPrimary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              if (env.totalServices > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected 
                                        ? Colors.white.withValues(alpha: 0.2)
                                        : AppColors.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${env.totalServices}',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isSelected ? Colors.white : AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            )),
        ],
      ),
    );
  }
  
  /// 构建空环境状态
  Widget _buildEmptyEnvironments() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(
            Icons.layers_outlined,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 12),
          Text(
            '暂无环境',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '点击右上角"创建"按钮添加第一个环境',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
  
  /// 构建应用列表
  Widget _buildAppList() {
    return Obx(() {
      if (controller.project.value!.environments == null || 
          controller.project.value!.environments!.isEmpty) {
        return EmptyState(
          icon: Icons.apps,
          message: 'project_detail_no_apps'.tr,
          description: 'project_detail_no_apps_desc'.tr,
        );
      }
      
      final env = controller.project.value!.environments![
        controller.selectedEnvironmentIndex.value
      ];
      
      // 收集所有服务
      final apps = env.applications ?? [];
      final composes = env.compose ?? [];
      final mysql = env.mysql ?? [];
      final postgres = env.postgres ?? [];
      final redis = env.redis ?? [];
      final mongo = env.mongo ?? [];
      final mariadb = env.mariadb ?? [];
      
      final totalServices = env.totalServices;
      
      if (totalServices == 0) {
        return EmptyState(
          icon: Icons.apps,
          message: 'project_detail_no_apps'.tr,
          description: 'project_detail_no_apps_desc'.tr,
        );
      }
      
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          // 应用列表
          if (apps.isNotEmpty) ...[
            _buildSectionHeader('应用 (${apps.length})', Icons.web),
            ...apps.map((app) => _buildAppItem(app)),
            const SizedBox(height: 12),
          ],
          
          // Compose 服务列表
          if (composes.isNotEmpty) ...[
            _buildSectionHeader('Compose (${composes.length})', Icons.layers),
            ...composes.map((comp) => _buildComposeItem(comp)),
            const SizedBox(height: 12),
          ],
          
          // 数据库服务列表
          if (mysql.isNotEmpty) ...[
            _buildSectionHeader('MySQL (${mysql.length})', Icons.storage),
            ...mysql.map((db) => _buildDatabaseItem(db, 'MySQL')),
            const SizedBox(height: 12),
          ],
          if (postgres.isNotEmpty) ...[
            _buildSectionHeader('PostgreSQL (${postgres.length})', Icons.storage),
            ...postgres.map((db) => _buildDatabaseItem(db, 'PostgreSQL')),
            const SizedBox(height: 12),
          ],
          if (redis.isNotEmpty) ...[
            _buildSectionHeader('Redis (${redis.length})', Icons.memory),
            ...redis.map((db) => _buildDatabaseItem(db, 'Redis')),
            const SizedBox(height: 12),
          ],
          if (mongo.isNotEmpty) ...[
            _buildSectionHeader('MongoDB (${mongo.length})', Icons.storage),
            ...mongo.map((db) => _buildDatabaseItem(db, 'MongoDB')),
            const SizedBox(height: 12),
          ],
          if (mariadb.isNotEmpty) ...[
            _buildSectionHeader('MariaDB (${mariadb.length})', Icons.storage),
            ...mariadb.map((db) => _buildDatabaseItem(db, 'MariaDB')),
          ],
        ],
      );
    });
  }
  
  /// 构建应用项（显示详细信息）
  Widget _buildAppItem(ApplicationModel app) {
    return AnimatedListItem(
      index: 0,
      animation: controller.animationController,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => controller.viewApp(app),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.web,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            app.appName,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusBadge(app.applicationStatus),
                  ],
                ),
                
                // 显示详细配置信息
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (app.sourceType != null)
                      _buildInfoChip(
                        Icons.source,
                        '源: ${app.sourceTypeDisplay}',
                        AppColors.geekblue,
                      ),
                    if (app.buildType != null)
                      _buildInfoChip(
                        Icons.build,
                        '构建: ${app.buildTypeDisplay}',
                        AppColors.orange,
                      ),
                    if (app.replicas != null && app.replicas! > 0)
                      _buildInfoChip(
                        Icons.copy_all,
                        '副本: ${app.replicas}',
                        AppColors.green,
                      ),
                    if (app.dockerImage != null)
                      _buildInfoChip(
                        Icons.inventory_2,
                        app.dockerImage!.split('/').last.split(':').first,
                        AppColors.purple,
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
  
  /// 构建信息芯片
  Widget _buildInfoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
  
  /// 构建Compose项
  Widget _buildComposeItem(ComposeModel compose) {
    return AnimatedListItem(
      index: 0,
      animation: controller.animationController,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => controller.viewCompose(compose),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.purple.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.layers,
                    color: AppColors.purple,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            compose.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.purple.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Compose',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.purple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        compose.appName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(compose.composeStatus),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  /// 构建状态徽章
  Widget _buildStatusBadge(String? status) {
    if (status == null || status.isEmpty) {
      return StatusBadge.idle();
    }
    
    switch (status.toLowerCase()) {
      case 'running':
      case 'done':
        return StatusBadge.running();
      case 'stopped':
      case 'idle':
        return StatusBadge.stopped();
      case 'error':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.volcano.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'status_error'.tr,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.volcano,
            ),
          ),
        );
      default:
        return StatusBadge.idle();
    }
  }
  
  /// 构建分组标题
  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
  
  /// 构建数据库服务项
  Widget _buildDatabaseItem(DatabaseServiceModel db, String dbType) {
    return AnimatedListItem(
      index: 0,
      animation: controller.animationController,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => controller.viewDatabase(db, dbType),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.cyan.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.storage,
                    color: AppColors.cyan,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              db.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.cyan.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              dbType,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.cyan,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        db.appName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (db.dockerImage != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '镜像: ${db.dockerImage}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                _buildStatusBadge(db.applicationStatus),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

