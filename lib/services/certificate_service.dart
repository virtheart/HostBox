import 'package:get/get.dart';
import '../models/certificate_model.dart';
import 'api_client.dart';

/// 证书服务
class CertificateService extends GetxService {
  final ApiClient _apiClient = Get.find();

  /// 获取所有证书
  Future<List<CertificateModel>> getAllCertificates() async {
    try {
      final response = await _apiClient.get('/certificates.all');
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data is List 
            ? response.data as List
            : [];
        
        return data
            .map((json) => CertificateModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  /// 获取单个证书
  Future<CertificateModel?> getOneCertificate(String certificateId) async {
    try {
      final response = await _apiClient.get(
        '/certificates.one',
        params: {'certificateId': certificateId},
      );
      
      if (response.statusCode == 200 && response.data != null) {
        return CertificateModel.fromJson(response.data as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// 创建证书
  Future<CertificateModel?> createCertificate({
    required String name,
    required String certificateData,
    required String privateKey,
    bool? autoRenew,
    required String organizationId,
    String? serverId,
  }) async {
    try {
      final response = await _apiClient.post(
        '/certificates.create',
        data: {
          'name': name,
          'certificateData': certificateData,
          'privateKey': privateKey,
          'autoRenew': autoRenew,
          'organizationId': organizationId,
          'serverId': serverId,
        },
      );
      
      if (response.statusCode == 200 && response.data != null) {
        return CertificateModel.fromJson(response.data as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// 删除证书
  Future<bool> removeCertificate(String certificateId) async {
    try {
      final response = await _apiClient.post(
        '/certificates.remove',
        data: {'certificateId': certificateId},
      );
      
      return response.statusCode == 200;
    } catch (e) {
      rethrow;
    }
  }
}

