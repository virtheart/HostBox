import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../config/app_colors.dart';

/// SSH 密钥控制器
class SSHKeysController extends GetxController {
  final ApiClient _apiClient = Get.find<ApiClient>();

  // 响应式数据
  final isLoading = false.obs;
  final sshKeys = <Map<String, dynamic>>[].obs;

  // 表单控制器
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    loadSSHKeys();
  }

  @override
  void onClose() {
    nameController.dispose();
    descriptionController.dispose();
    super.onClose();
  }

  /// 加载 SSH 密钥列表
  Future<void> loadSSHKeys() async {
    try {
      isLoading.value = true;
      debugPrint('🔑 加载 SSH 密钥列表');

      // TODO: 调用实际的 API
      // final response = await _apiClient.get('/sshKey.all');
      // sshKeys.value = List<Map<String, dynamic>>.from(response.data ?? []);

      // 暂时返回空列表
      sshKeys.value = [];
    } catch (e) {
      debugPrint('❌ 加载 SSH 密钥失败: $e');
      Get.snackbar(
        'common_error'.tr,
        'ssh_load_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// 显示添加 SSH 密钥对话框
  void showAddSSHKeyDialog(BuildContext context) {
    nameController.clear();
    descriptionController.clear();

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          width: 600,
          constraints: const BoxConstraints(maxHeight: 700),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 标题
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ssh_add_key'.tr,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Get.back(),
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'ssh_dialog_desc'.tr,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 24),

              // 生成按钮
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => generateSSHKey('rsa'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                          color: AppColors.textSecondary.withValues(alpha: 0.2),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'ssh_generate_rsa'.tr,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => generateSSHKey('ed25519'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                          color: AppColors.textSecondary.withValues(alpha: 0.2),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'ssh_generate_ed25519'.tr,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Name 字段
              Text(
                'ssh_name'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  hintText: 'ssh_name_hint'.tr,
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
              const SizedBox(height: 16),

              // Description 字段
              Text(
                'ssh_description'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descriptionController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'ssh_description_hint'.tr,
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
              const SizedBox(height: 24),

              // 密钥显示区域（动态）
              Obx(() {
                if (_generatedKey.value == null) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildKeyField(
                      'ssh_private_key'.tr,
                      _generatedKey.value!['privateKey'] ?? '',
                    ),
                    const SizedBox(height: 16),
                    _buildKeyField(
                      'ssh_public_key'.tr,
                      _generatedKey.value!['publicKey'] ?? '',
                    ),
                    const SizedBox(height: 20),
                  ],
                );
              }),

              // 操作按钮
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Obx(() {
                    if (_generatedKey.value != null) {
                      return Row(
                        children: [
                          TextButton(
                            onPressed: () => downloadPrivateKey(),
                            child: Row(
                              children: [
                                const Icon(Icons.download, size: 16),
                                const SizedBox(width: 6),
                                Text('ssh_download_private'.tr),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => downloadPublicKey(),
                            child: Row(
                              children: [
                                const Icon(Icons.download, size: 16),
                                const SizedBox(width: 6),
                                Text('ssh_download_public'.tr),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                  ElevatedButton(
                    onPressed: () => createSSHKey(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'common_create'.tr,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  final _generatedKey = Rx<Map<String, dynamic>?>(null);

  /// 生成 SSH 密钥
  Future<void> generateSSHKey(String type) async {
    try {
      debugPrint('🔑 生成 SSH 密钥: $type');

      final response = await _apiClient.post(
        '/sshKey.generate',
        data: {'type': type},
      );

      if (response.data != null && response.data is List && response.data.isNotEmpty) {
        final result = response.data[0]['result']['data']['json'];
        _generatedKey.value = result;

        Get.snackbar(
          'common_success'.tr,
          'ssh_generated'.tr,
          snackPosition: SnackPosition.TOP,
          backgroundColor: AppColors.green.withValues(alpha: 0.1),
          colorText: AppColors.green,
        );
      }
    } catch (e) {
      debugPrint('❌ 生成 SSH 密钥失败: $e');
      Get.snackbar(
        'common_error'.tr,
        'ssh_generate_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
    }
  }

  /// 构建密钥字段
  Widget _buildKeyField(String label, String value) {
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
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.textSecondary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.textSecondary.withValues(alpha: 0.1),
            ),
          ),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontFamily: 'monospace',
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  /// 创建 SSH 密钥
  Future<void> createSSHKey() async {
    if (nameController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'ssh_name_required'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
      return;
    }

    if (_generatedKey.value == null) {
      Get.snackbar(
        'common_error'.tr,
        'ssh_generate_first'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
      return;
    }

    try {
      debugPrint('🔑 创建 SSH 密钥');

      // TODO: 调用实际的 API
      // await _apiClient.post('/sshKey.create', data: {
      //   'name': nameController.text,
      //   'description': descriptionController.text,
      //   'publicKey': _generatedKey.value!['publicKey'],
      //   'privateKey': _generatedKey.value!['privateKey'],
      // });

      Get.back();
      Get.snackbar(
        'common_success'.tr,
        'ssh_created'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.green.withValues(alpha: 0.1),
        colorText: AppColors.green,
      );

      loadSSHKeys();
    } catch (e) {
      debugPrint('❌ 创建 SSH 密钥失败: $e');
      Get.snackbar(
        'common_error'.tr,
        'ssh_create_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
    }
  }

  /// 删除 SSH 密钥
  Future<void> deleteSSHKey(String sshKeyId) async {
    try {
      debugPrint('🔑 删除 SSH 密钥: $sshKeyId');

      // TODO: 调用实际的 API
      // await _apiClient.delete('/sshKey.delete', params: {'sshKeyId': sshKeyId});

      Get.snackbar(
        'common_success'.tr,
        'ssh_deleted'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.green.withValues(alpha: 0.1),
        colorText: AppColors.green,
      );

      loadSSHKeys();
    } catch (e) {
      debugPrint('❌ 删除 SSH 密钥失败: $e');
      Get.snackbar(
        'common_error'.tr,
        'ssh_delete_error'.tr,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.red.withValues(alpha: 0.1),
        colorText: AppColors.red,
      );
    }
  }

  /// 下载私钥
  void downloadPrivateKey() {
    // TODO: 实现文件下载
    Get.snackbar(
      'common_info'.tr,
      'ssh_download_coming_soon'.tr,
      snackPosition: SnackPosition.TOP,
    );
  }

  /// 下载公钥
  void downloadPublicKey() {
    // TODO: 实现文件下载
    Get.snackbar(
      'common_info'.tr,
      'ssh_download_coming_soon'.tr,
      snackPosition: SnackPosition.TOP,
    );
  }
}

