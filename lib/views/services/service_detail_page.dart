import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../widgets/common/breathing_dot.dart';
import 'service_detail_controller.dart';
import 'widgets/domain_item_widget.dart';

/// 服务详情页（支持应用、数据库等多种类型）
class ServiceDetailPage extends GetView<ServiceDetailController> {
  const ServiceDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // 顶部导航栏
            _buildHeader(),
            // 内容区域
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (controller.serviceData.value == null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 64,
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '服务不存在',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.textSecondary.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    // Tab 栏
                    _buildTabBar(),
                    const SizedBox(height: 16),
                    // Tab 内容
                    Expanded(
                      child: _buildTabContent(),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建顶部导航栏
  Widget _buildHeader() {
    return Obx(() {
      final serviceName = controller.serviceName;
      final appName = controller.appName;
      
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              AppColors.background,
            ],
          ),
        ),
        child: Column(
          children: [
            Row(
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
                
                // 服务图标
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: controller.serviceGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: controller.serviceColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    controller.serviceIcon,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                
                // 标题和状态
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        serviceName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            controller.serviceTypeDisplay,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (controller.status.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            BreathingDot(
                              color: controller.statusColor,
                              size: 6,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              controller.status,
                              style: TextStyle(
                                fontSize: 11,
                                color: controller.statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                
                // 操作菜单
                PopupMenuButton<String>(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.purple.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.more_vert,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  offset: const Offset(0, 10),
                  itemBuilder: (context) => controller.getMenuActions(),
                  onSelected: controller.handleMenuAction,
                ),
              ],
            ),
            // 服务标识符
            if (appName.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.textSecondary.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.fingerprint,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        appName,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontFamily: 'monospace',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      );
    });
  }

  /// 构建 Tab 栏
  Widget _buildTabBar() {
    return Container(
      height: 44,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Obx(() {
        final tabs = controller.tabs;
        final currentIndex = controller.currentTabIndex.value;
        
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(tabs.length, (index) {
              final isSelected = index == currentIndex;
              return GestureDetector(
                onTap: () async => await controller.onTabChanged(index),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: isSelected ? AppColors.primaryGradient : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tabs[index],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  /// 构建 Tab 内容
  Widget _buildTabContent() {
    return Obx(() {
      final tabs = controller.tabs;
      final index = controller.currentTabIndex.value;
      final tabName = tabs[index];
      
      switch (tabName) {
        case 'General':
          return _buildGeneralTab();
        case 'Environment':
          return _buildEnvironmentTab();
        case 'Domains':
          return _buildDomainsTab();
        case 'Deployments':
          return _buildDeploymentsTab();
        case 'Preview Deployments':
          return _buildPreviewDeploymentsTab();
        case 'Schedules':
          return _buildSchedulesTab();
        case 'Volume Backups':
          return _buildVolumeBackupsTab();
        case 'Logs':
          return _buildLogsTab();
        case 'Monitoring':
          return _buildMonitoringTab();
        case 'Advanced':
          return _buildAdvancedTab();
        default:
          return const SizedBox();
      }
    });
  }

  /// General 标签页
  Widget _buildGeneralTab() {
    // 根据服务类型显示不同的内容（serviceType 不会改变，不需要 Obx）
    if (controller.serviceType == 'application') {
      // 应用类型：显示 Provider 和 Build Type
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProviderSection(),
            const SizedBox(height: 20),
            _buildBuildTypeSection(),
          ],
        ),
      );
    } else if (controller.isDatabaseService) {
      // 数据库类型：显示凭证信息
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInternalCredentialsSection(),
            const SizedBox(height: 20),
            _buildExternalCredentialsSection(),
          ],
        ),
      );
    } else {
      // 其他类型：显示原有的信息卡片
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        child: Obx(() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 基本信息卡片
            _buildInfoCard(
              title: '基本信息',
              icon: Icons.info_outline,
              children: controller.getGeneralInfo(),
            ),
          ],
        )),
      );
    }
  }

  /// 构建 Provider 配置部分
  Widget _buildProviderSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.1),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题和保存按钮
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'service_provider_title'.tr,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'service_provider_subtitle'.tr,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: () => controller.saveProviderConfig(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'service_save'.tr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Provider 选项
          Obx(() => Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildProviderOption('github', 'service_provider_github'.tr, Icons.code),
              _buildProviderOption('gitlab', 'service_provider_gitlab'.tr, Icons.code_outlined),
              _buildProviderOption('bitbucket', 'service_provider_bitbucket'.tr, Icons.cloud_outlined),
              _buildProviderOption('gitea', 'service_provider_gitea'.tr, Icons.cloud_circle_outlined),
              _buildProviderOption('docker', 'service_provider_docker'.tr, Icons.widgets),
              _buildProviderOption('git', 'service_provider_git'.tr, Icons.source),
              _buildProviderOption('drop', 'service_provider_drop'.tr, Icons.upload_file),
            ],
          )),
          const SizedBox(height: 20),
          
          // Git Provider 空状态提示
          Obx(() => _buildGitProviderEmptyState()),
          
          // Docker 类型字段（仅在选择 Docker 时显示）
          Obx(() {
            if (controller.selectedProvider.value != 'docker') {
              return const SizedBox.shrink();
            }
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Docker Image 字段
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'service_docker_image'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: controller.dockerImageController,
                      decoration: InputDecoration(
                        hintText: 'service_docker_image_hint'.tr,
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        filled: true,
                        fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Registry URL
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'service_registry_url'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: controller.registryUrlController,
                      decoration: InputDecoration(
                        hintText: 'service_registry_url_hint'.tr,
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        filled: true,
                        fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Username 和 Password 并排
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'service_username'.tr,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: controller.usernameController,
                            decoration: InputDecoration(
                              hintText: 'service_username_hint'.tr,
                              hintStyle: TextStyle(
                                color: AppColors.textSecondary.withValues(alpha: 0.5),
                              ),
                              filled: true,
                              fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'service_password'.tr,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Obx(() => TextField(
                            controller: controller.passwordController,
                            obscureText: !controller.isPasswordVisible.value,
                            decoration: InputDecoration(
                              hintText: 'service_password_hint'.tr,
                              hintStyle: TextStyle(
                                color: AppColors.textSecondary.withValues(alpha: 0.5),
                              ),
                              filled: true,
                              fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  controller.isPasswordVisible.value
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: controller.togglePasswordVisibility,
                              ),
                            ),
                          )),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
          
          // Drop 类型字段（仅在选择 Drop 时显示）
          Obx(() {
            if (controller.selectedProvider.value != 'drop') {
              return const SizedBox.shrink();
            }
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Build Path 字段
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'service_drop_build_path'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: controller.buildPathController,
                      decoration: InputDecoration(
                        hintText: 'service_drop_build_path_hint'.tr,
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        filled: true,
                        fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Zip File 上传区域
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'service_drop_zip_file'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {
                        // TODO: 实现文件上传
                        Get.snackbar(
                          'common_info'.tr,
                          'service_drop_upload_coming_soon'.tr,
                          snackPosition: SnackPosition.TOP,
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(48),
                        decoration: BoxDecoration(
                          color: AppColors.textSecondary.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.textSecondary.withValues(alpha: 0.2),
                            width: 2,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.cloud_upload_outlined,
                              size: 48,
                              color: AppColors.textSecondary.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'service_drop_upload_title'.tr,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary.withValues(alpha: 0.7),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'service_drop_upload_subtitle'.tr,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary.withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
          
          // Git 类型字段（仅在选择 Git 时显示）
          Obx(() {
            if (controller.selectedProvider.value != 'git') {
              return const SizedBox.shrink();
            }
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Repository URL 字段
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'service_git_repository_url'.tr,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Get.toNamed('/ssh-keys'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            side: BorderSide(
                              color: AppColors.textSecondary.withValues(alpha: 0.2),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          icon: const Icon(Icons.key, size: 14),
                          label: Text(
                            'service_git_add_ssh_key'.tr,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: controller.repositoryUrlController,
                      decoration: InputDecoration(
                        hintText: 'service_git_repository_url_hint'.tr,
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        filled: true,
                        fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Branch 和 Build Path 并排
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'service_git_branch'.tr,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: controller.branchController,
                            decoration: InputDecoration(
                              hintText: 'service_git_branch_hint'.tr,
                              hintStyle: TextStyle(
                                color: AppColors.textSecondary.withValues(alpha: 0.5),
                              ),
                              filled: true,
                              fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'service_git_build_path'.tr,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: controller.buildPathController,
                            decoration: InputDecoration(
                              hintText: 'service_git_build_path_hint'.tr,
                              hintStyle: TextStyle(
                                color: AppColors.textSecondary.withValues(alpha: 0.5),
                              ),
                              filled: true,
                              fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Watch Paths 字段
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'service_git_watch_paths'.tr,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.help_outline,
                          size: 16,
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: controller.watchPathsController,
                      decoration: InputDecoration(
                        hintText: 'service_git_watch_paths_hint'.tr,
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        filled: true,
                        fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Enable Submodules 开关
                Obx(() => Row(
                  children: [
                    Switch(
                      value: controller.enableSubmodules.value,
                      onChanged: (value) {
                        controller.enableSubmodules.value = value;
                      },
                      activeTrackColor: AppColors.green,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'service_git_enable_submodules'.tr,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                )),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// 构建 Build Type 特定字段
  Widget _buildBuildTypeSpecificFields() {
    switch (controller.selectedBuildType.value) {
      case 'dockerfile':
        return _buildDockerfileFields();
      case 'railpack':
        return _buildRailpackFields();
      case 'nixpacks':
        return _buildNixpacksFields();
      case 'heroku_buildpacks':
        return _buildHerokuBuildpacksFields();
      case 'paketo_buildpacks':
        return const SizedBox.shrink(); // No extra fields
      case 'static':
        return _buildStaticFields();
      default:
        return const SizedBox.shrink();
    }
  }
  
  /// Dockerfile 特定字段
  Widget _buildDockerfileFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Docker File
        _buildTextField(
          label: 'service_dockerfile'.tr,
          controller: controller.dockerFileController,
          hintText: 'service_dockerfile_hint'.tr,
        ),
        const SizedBox(height: 16),
        
        // Docker Context Path
        _buildTextField(
          label: 'service_docker_context_path'.tr,
          controller: controller.dockerContextPathController,
          hintText: 'service_docker_context_path_hint'.tr,
        ),
        const SizedBox(height: 16),
        
        // Docker Build Stage
        _buildTextField(
          label: 'service_docker_build_stage'.tr,
          controller: controller.dockerBuildStageController,
          hintText: 'service_docker_build_stage_hint'.tr,
          description: 'service_docker_build_stage_desc'.tr,
        ),
      ],
    );
  }
  
  /// Railpack 特定字段
  Widget _buildRailpackFields() {
    return _buildTextField(
      label: 'service_railpack_version'.tr,
      controller: controller.railpackVersionController,
      hintText: 'service_railpack_version_hint'.tr,
    );
  }
  
  /// Nixpacks 特定字段
  Widget _buildNixpacksFields() {
    return _buildTextField(
      label: 'service_publish_directory'.tr,
      controller: controller.publishDirectoryController,
      hintText: 'service_publish_directory_hint'.tr,
      description: 'service_publish_directory_desc'.tr,
    );
  }
  
  /// Heroku Buildpacks 特定字段
  Widget _buildHerokuBuildpacksFields() {
    return _buildTextField(
      label: 'service_heroku_version'.tr,
      controller: controller.herokuVersionController,
      hintText: 'service_heroku_version_hint'.tr,
      optional: true,
    );
  }
  
  /// Static 特定字段
  Widget _buildStaticFields() {
    return Obx(() => Row(
      children: [
        Checkbox(
          value: controller.isSinglePageApplication.value,
          onChanged: (value) {
            controller.isSinglePageApplication.value = value ?? false;
          },
          activeColor: AppColors.green,
        ),
        const SizedBox(width: 8),
        Text(
          'service_static_spa'.tr,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    ));
  }
  
  /// 通用文本字段构建器
  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    String? description,
    bool optional = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            if (optional) ...[
              const SizedBox(width: 6),
              Text(
                '(Optional)',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary.withValues(alpha: 0.6),
                ),
              ),
            ],
          ],
        ),
        if (description != null) ...[
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
              height: 1.5,
            ),
          ),
        ],
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: AppColors.textSecondary.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  /// 构建 Git Provider 空状态提示
  Widget _buildGitProviderEmptyState() {
    final provider = controller.selectedProvider.value;
    bool isEmpty = false;
    
    // 检查不同 Git Provider 的数据是否为空
    switch (provider) {
      case 'github':
        isEmpty = controller.githubProviders.value.isEmpty;
        break;
      case 'gitlab':
        isEmpty = controller.gitlabProviders.value.isEmpty;
        break;
      case 'bitbucket':
        isEmpty = controller.bitbucketProviders.value.isEmpty;
        break;
      case 'gitea':
        isEmpty = controller.giteaProviders.value.isEmpty;
        break;
      default:
        isEmpty = false;
    }
    
    // 如果不为空或不是 Git Provider，返回空 Widget
    if (!isEmpty || !['github', 'gitlab', 'bitbucket', 'gitea'].contains(provider)) {
      return const SizedBox.shrink();
    }
    
    // 显示提示信息
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 20,
                color: AppColors.gold,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'service_git_provider_empty_message'.tr,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary.withValues(alpha: 0.85),
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => Get.toNamed('/git-providers'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              elevation: 0,
            ),
            icon: const Icon(Icons.settings, size: 18),
            label: Text(
              'service_git_provider_settings_button'.tr,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  /// 构建 Provider 选项
  Widget _buildProviderOption(String value, String label, IconData icon) {
    final isSelected = controller.selectedProvider.value == value;
    
    return InkWell(
      onTap: () => controller.selectedProvider.value = value,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.geekblue.withValues(alpha: 0.1) 
              : AppColors.textSecondary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected 
                ? AppColors.geekblue 
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? AppColors.geekblue : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.geekblue : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建 Build Type 配置部分
  Widget _buildBuildTypeSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.1),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题和保存按钮
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'service_build_type_title'.tr,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'service_build_type_subtitle'.tr,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: () => controller.saveBuildTypeConfig(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'service_save'.tr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // 信息提示框
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.geekblue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.geekblue.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: AppColors.geekblue,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'service_build_type_info'.tr,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.geekblue,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          // Build Type 选项
          Text(
            'service_build_type_label'.tr,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Obx(() => Column(
            children: [
              _buildBuildTypeOption('dockerfile', 'service_build_type_dockerfile'.tr),
              const SizedBox(height: 8),
              _buildBuildTypeOption('railpack', 'service_build_type_railpack'.tr, isNew: true),
              const SizedBox(height: 8),
              _buildBuildTypeOption('nixpacks', 'service_build_type_nixpacks'.tr),
              const SizedBox(height: 8),
              _buildBuildTypeOption('heroku_buildpacks', 'service_build_type_heroku'.tr),
              const SizedBox(height: 8),
              _buildBuildTypeOption('paketo_buildpacks', 'service_build_type_paketo'.tr),
              const SizedBox(height: 8),
              _buildBuildTypeOption('static', 'service_build_type_static'.tr),
            ],
          )),
          const SizedBox(height: 20),
          
          // 根据 Build Type 显示不同的配置字段
          Obx(() => _buildBuildTypeSpecificFields()),
        ],
      ),
    );
  }

  /// 构建 Build Type 选项
  Widget _buildBuildTypeOption(String value, String label, {bool isNew = false}) {
    final isSelected = controller.selectedBuildType.value == value;
    
    return InkWell(
      onTap: () => controller.selectedBuildType.value = value,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.geekblue.withValues(alpha: 0.05) 
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected 
                ? AppColors.geekblue 
                : AppColors.textSecondary.withValues(alpha: 0.1),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.geekblue : AppColors.textSecondary,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.geekblue,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.geekblue : AppColors.textPrimary,
              ),
            ),
            if (isNew) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'service_new_label'.tr,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 构建内部凭证部分（数据库）
  Widget _buildInternalCredentialsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.1),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'service_internal_credentials'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          
          // User 和 Password 并排
          Row(
            children: [
              Expanded(
                child: _buildCredentialField(
                  label: 'service_db_user'.tr,
                  value: controller.databaseUser,
                  isReadOnly: true,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Obx(() => _buildCredentialField(
                  label: 'service_db_password'.tr,
                  value: controller.databasePassword,
                  isPassword: !controller.isInternalPasswordVisible.value,
                  isReadOnly: true,
                  showVisibilityToggle: true,
                  onVisibilityToggle: controller.toggleInternalPasswordVisibility,
                  showCopyButton: true,
                  copyValue: controller.databasePassword,
                )),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Internal Port 和 Internal Host 并排
          Row(
            children: [
              Expanded(
                child: _buildCredentialField(
                  label: 'service_db_internal_port'.tr,
                  value: controller.internalPort,
                  isReadOnly: true,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildCredentialField(
                  label: 'service_db_internal_host'.tr,
                  value: controller.internalHost,
                  isReadOnly: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Internal Connection URL
          Obx(() => _buildCredentialField(
            label: 'service_db_connection_url'.tr,
            value: controller.internalConnectionUrl,
            isPassword: !controller.isInternalConnectionUrlVisible.value,
            isReadOnly: true,
            showVisibilityToggle: true,
            onVisibilityToggle: controller.toggleInternalConnectionUrlVisibility,
            showCopyButton: true,
            copyValue: controller.internalConnectionUrl,
          )),
        ],
      ),
    );
  }

  /// 构建外部凭证部分（数据库）
  Widget _buildExternalCredentialsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.1),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'service_external_credentials'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'service_db_external_desc'.tr,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          
          // External Port
          _buildCredentialField(
            label: 'service_db_external_port'.tr,
            value: controller.externalPortController.text,
            controller: controller.externalPortController,
            isReadOnly: false,
          ),
          const SizedBox(height: 20),
          
          // Save 按钮
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: () => controller.saveDatabaseCredentials(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: Text(
                'service_save'.tr,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建凭证字段
  Widget _buildCredentialField({
    required String label,
    required String value,
    TextEditingController? controller,
    bool isPassword = false,
    bool isReadOnly = true,
    bool showVisibilityToggle = false,
    VoidCallback? onVisibilityToggle,
    bool showCopyButton = false,
    String? copyValue,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller ?? TextEditingController(text: value),
          readOnly: isReadOnly,
          obscureText: isPassword,
          decoration: InputDecoration(
            hintText: label,
            hintStyle: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: isReadOnly 
                ? AppColors.textSecondary.withValues(alpha: 0.05)
                : AppColors.textSecondary.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showVisibilityToggle && onVisibilityToggle != null)
                  IconButton(
                    icon: Icon(
                      isPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: onVisibilityToggle,
                  ),
                if (showCopyButton && copyValue != null)
                  IconButton(
                    icon: const Icon(
                      Icons.copy_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: copyValue));
                      Get.snackbar(
                        'common_success'.tr,
                        'service_copy_success'.tr,
                        snackPosition: SnackPosition.TOP,
                        duration: const Duration(seconds: 1),
                        backgroundColor: AppColors.green.withValues(alpha: 0.1),
                        colorText: AppColors.green,
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Environment 标签页
  Widget _buildEnvironmentTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      child: Obx(() {
        final env = controller.environmentVariables;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.textSecondary.withValues(alpha: 0.1),
                ),
              ),
              child: SelectableText(
                env.isEmpty ? '# 暂无环境变量' : env,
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
      }),
    );
  }

  /// Domains 标签页
  Widget _buildDomainsTab() {
    return Obx(() {
      final tabData = controller.tabDataCache[controller.currentTabIndex.value];
      final domains = (tabData?['domains'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      
      if (domains.isEmpty) {
        return _buildEmptyState(
          icon: Icons.language,
          title: 'domains_empty_title'.tr,
          description: 'domains_empty_desc'.tr,
        );
      }
      
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 域名数量统计
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '${domains.length} ${'domains_count'.tr}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary.withValues(alpha: 0.7),
                ),
              ),
            ),
            
            // 域名列表
            ...domains.map((domain) => DomainItemWidget(
              domain: domain,
              controller: controller,
            )),
          ],
        ),
      );
    });
  }

  /// 构建空状态
  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary.withValues(alpha: 0.7),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Deployments 标签页
  Widget _buildDeploymentsTab() {
    return _buildPlaceholderTab('部署历史', Icons.history);
  }

  /// Preview Deployments 标签页
  Widget _buildPreviewDeploymentsTab() {
    return _buildPlaceholderTab('预览部署', Icons.preview);
  }

  /// Schedules 标签页
  Widget _buildSchedulesTab() {
    return _buildPlaceholderTab('定时任务', Icons.schedule);
  }

  /// Volume Backups 标签页
  Widget _buildVolumeBackupsTab() {
    return _buildPlaceholderTab('卷备份', Icons.backup);
  }

  /// Logs 标签页
  Widget _buildLogsTab() {
    return _buildPlaceholderTab('日志', Icons.article_outlined);
  }

  /// Monitoring 标签页
  Widget _buildMonitoringTab() {
    return _buildPlaceholderTab('监控', Icons.monitor_heart_outlined);
  }

  /// 占位符标签页
  Widget _buildPlaceholderTab(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: AppColors.textSecondary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            '$title功能即将推出',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  /// Advanced 标签页
  Widget _buildAdvancedTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      child: Obx(() {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: controller.getAdvancedConfig(),
        );
      }),
    );
  }

  /// 构建信息卡片
  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          if (children.isNotEmpty) ...[
            const SizedBox(height: 16),
            ...children,
          ],
        ],
      ),
    );
  }
}

