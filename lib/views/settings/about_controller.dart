import 'package:get/get.dart';
import '../../services/settings_service.dart';

/// 关于页面控制器
class AboutController extends GetxController {
  final _settingsService = Get.find<SettingsService>();

  final isLoading = true.obs;
  final version = ''.obs;
  final latestVersion = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadVersionInfo();
  }

  /// 加载版本信息
  Future<void> loadVersionInfo() async {
    try {
      isLoading.value = true;
      
      // 获取当前版本
      final currentVersion = await _settingsService.getDokployVersion();
      version.value = currentVersion;

      // 获取最新版本
      final latest = await _settingsService.getLatestVersion();
      latestVersion.value = latest;

    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'about_load_version_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// 检查更新
  Future<void> checkForUpdates() async {
    try {
      final updateData = await _settingsService.checkForUpdates();
      
      if (updateData != null && updateData['hasUpdate'] == true) {
        Get.snackbar(
          'about_update_available'.tr,
          'about_update_available_desc'.tr,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 5),
        );
      } else {
        Get.snackbar(
          'common_success'.tr,
          'about_up_to_date'.tr,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.snackbar(
        'common_error'.tr,
        'about_check_update_error'.tr,
        snackPosition: SnackPosition.TOP,
      );
    }
  }
}

