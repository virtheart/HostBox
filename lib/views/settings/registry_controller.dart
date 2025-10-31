import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../services/registry_service.dart';

/// 镜像仓库控制器
class RegistryController extends GetxController {
  final _registryService = RegistryService();

  final registries = <Map<String, dynamic>>[].obs;
  final isLoading = true.obs;
  final isTesting = false.obs;

  // 表单字段
  final nameController = TextEditingController();
  final urlController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final imagePrefixController = TextEditingController();
  final registryType = 'cloud'.obs;

  @override
  void onInit() {
    super.onInit();
    loadRegistries();
  }

  @override
  void onClose() {
    nameController.dispose();
    urlController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    imagePrefixController.dispose();
    super.onClose();
  }

  /// 加载镜像仓库列表
  Future<void> loadRegistries() async {
    try {
      isLoading.value = true;
      final data = await _registryService.getAllRegistries();
      registries.value = data;
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'registry_load_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// 显示添加镜像仓库对话框
  void showAddRegistryDialog(BuildContext context) {
    // 清空表单
    nameController.clear();
    urlController.clear();
    usernameController.clear();
    passwordController.clear();
    imagePrefixController.clear();
    registryType.value = 'cloud';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('registry_add'.tr),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'registry_name'.tr,
                  hintText: 'registry_name_hint'.tr,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: urlController,
                decoration: InputDecoration(
                  labelText: 'registry_url'.tr,
                  hintText: 'registry_url_hint'.tr,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: usernameController,
                decoration: InputDecoration(
                  labelText: 'registry_username'.tr,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                decoration: InputDecoration(
                  labelText: 'registry_password'.tr,
                  border: const OutlineInputBorder(),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: imagePrefixController,
                decoration: InputDecoration(
                  labelText: 'registry_image_prefix'.tr,
                  hintText: 'registry_image_prefix_hint'.tr,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _testConnection(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.geekblue,
                        foregroundColor: Colors.white,
                      ),
                      icon: Obx(() => isTesting.value
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle, size: 20)),
                      label: Text('registry_test_connection'.tr),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('common_cancel'.tr),
          ),
          ElevatedButton(
            onPressed: () => _handleAddRegistry(context),
            child: Text('common_create'.tr),
          ),
        ],
      ),
    );
  }

  /// 测试连接
  Future<void> _testConnection(BuildContext context) async {
    if (urlController.text.isEmpty ||
        usernameController.text.isEmpty ||
        passwordController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'registry_fill_required_fields'.tr,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    try {
      isTesting.value = true;
      final success = await _registryService.testRegistry(
        username: usernameController.text,
        password: passwordController.text,
        registryUrl: urlController.text,
        registryType: registryType.value,
        imagePrefix: imagePrefixController.text.isEmpty
            ? null
            : imagePrefixController.text,
      );

      if (success) {
        Get.snackbar(
          'common_success'.tr,
          'registry_connection_success'.tr,
          snackPosition: SnackPosition.TOP,
        );
      } else {
        Get.snackbar(
          'common_error'.tr,
          'registry_connection_failed'.tr,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'registry_connection_failed'.tr,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isTesting.value = false;
    }
  }

  /// 处理添加镜像仓库
  Future<void> _handleAddRegistry(BuildContext context) async {
    if (nameController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'registry_name_required'.tr,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (urlController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'registry_url_required'.tr,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (usernameController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'registry_username_required'.tr,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (passwordController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'registry_password_required'.tr,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    try {
      await _registryService.createRegistry(
        registryName: nameController.text,
        username: usernameController.text,
        password: passwordController.text,
        registryUrl: urlController.text,
        registryType: registryType.value,
        imagePrefix: imagePrefixController.text.isEmpty
            ? null
            : imagePrefixController.text,
      );

      Navigator.pop(context);
      Get.snackbar(
        'common_success'.tr,
        'registry_created'.tr,
        snackPosition: SnackPosition.TOP,
      );

      await loadRegistries();
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'registry_create_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  /// 删除镜像仓库
  Future<void> deleteRegistry(String registryId) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('common_confirm'.tr),
        content: Text('registry_delete_confirm'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('common_cancel'.tr),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: Text('common_delete'.tr),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _registryService.removeRegistry(registryId);
      Get.snackbar(
        'common_success'.tr,
        'registry_deleted'.tr,
        snackPosition: SnackPosition.TOP,
      );
      await loadRegistries();
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'registry_delete_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    }
  }
}

