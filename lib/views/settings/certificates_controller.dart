import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/certificate_model.dart';
import '../../services/certificate_service.dart';
import '../../models/user_model.dart';
import '../../services/user_service.dart';

/// 证书管理控制器
class CertificatesController extends GetxController {
  final _certificateService = CertificateService();
  final _userService = UserService();

  final certificates = <CertificateModel>[].obs;
  final isLoading = true.obs;

  // 表单字段
  final nameController = TextEditingController();
  final certificateDataController = TextEditingController();
  final privateKeyController = TextEditingController();
  final autoRenew = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadCertificates();
  }

  @override
  void onClose() {
    nameController.dispose();
    certificateDataController.dispose();
    privateKeyController.dispose();
    super.onClose();
  }

  /// 加载证书列表
  Future<void> loadCertificates() async {
    try {
      isLoading.value = true;
      final data = await _certificateService.getAllCertificates();
      certificates.value = data;
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'certificate_load_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// 显示添加证书对话框
  void showAddCertificateDialog(BuildContext context) {
    // 清空表单
    nameController.clear();
    certificateDataController.clear();
    privateKeyController.clear();
    autoRenew.value = false;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('certificate_add'.tr),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'certificate_name'.tr,
                  hintText: 'certificate_name_hint'.tr,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: certificateDataController,
                decoration: InputDecoration(
                  labelText: 'certificate_data'.tr,
                  hintText: 'certificate_data_hint'.tr,
                  border: const OutlineInputBorder(),
                ),
                maxLines: 5,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: privateKeyController,
                decoration: InputDecoration(
                  labelText: 'certificate_private_key'.tr,
                  hintText: 'certificate_private_key_hint'.tr,
                  border: const OutlineInputBorder(),
                ),
                maxLines: 5,
              ),
              const SizedBox(height: 16),
              Obx(() => CheckboxListTile(
                title: Text('certificate_auto_renew'.tr),
                value: autoRenew.value,
                onChanged: (value) => autoRenew.value = value ?? false,
                contentPadding: EdgeInsets.zero,
              )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('common_cancel'.tr),
          ),
          ElevatedButton(
            onPressed: () => _handleAddCertificate(context),
            child: Text('common_create'.tr),
          ),
        ],
      ),
    );
  }

  /// 处理添加证书
  Future<void> _handleAddCertificate(BuildContext context) async {
    if (nameController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'certificate_name_required'.tr,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (certificateDataController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'certificate_data_required'.tr,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (privateKeyController.text.isEmpty) {
      Get.snackbar(
        'common_error'.tr,
        'certificate_private_key_required'.tr,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    try {
      // 获取用户信息以获取 organizationId
      final UserModel? userModel = await _userService.getCurrentUser();
      if (userModel?.organizationId == null) {
        Get.snackbar(
          'common_error'.tr,
          'certificate_organization_error'.tr,
          snackPosition: SnackPosition.TOP,
        );
        return;
      }

      await _certificateService.createCertificate(
        name: nameController.text,
        certificateData: certificateDataController.text,
        privateKey: privateKeyController.text,
        autoRenew: autoRenew.value,
        organizationId: userModel!.organizationId!,
      );

      Navigator.pop(context);
      Get.snackbar(
        'common_success'.tr,
        'certificate_created'.tr,
        snackPosition: SnackPosition.TOP,
      );

      await loadCertificates();
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'certificate_create_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  /// 删除证书
  Future<void> deleteCertificate(String certificateId) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('common_confirm'.tr),
        content: Text('certificate_delete_confirm'.tr),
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
      await _certificateService.removeCertificate(certificateId);
      Get.snackbar(
        'common_success'.tr,
        'certificate_deleted'.tr,
        snackPosition: SnackPosition.TOP,
      );
      await loadCertificates();
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'certificate_delete_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    }
  }
}

