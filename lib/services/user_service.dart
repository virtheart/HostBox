import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/server_model.dart';
import 'api_client.dart';

/// 用户服务
class UserService {
  final ApiClient _apiClient = ApiClient();

  /// 获取当前用户信息
  /// 
  /// 根据 API 文档: https://dokploy.apifox.cn/
  /// 使用 user.get 接口获取用户信息
  Future<UserModel?> getCurrentUser() async {
    try {
      final response = await _apiClient.get('/user.get');
      
      if (response.statusCode == 200 && response.data != null) {
        return UserModel.fromJson(response.data as Map<String, dynamic>);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('获取用户信息失败: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('获取用户信息异常: $e');
      return null;
    }
  }

  /// 获取所有用户列表
  Future<List<UserModel>> getAllUsers() async {
    try {
      final response = await _apiClient.get('/user.all');
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data.map((json) => UserModel.fromJson(json as Map<String, dynamic>)).toList();
      }
      return [];
    } on DioException catch (e) {
      debugPrint('获取用户列表失败: ${e.message}');
      return [];
    } catch (e) {
      debugPrint('获取用户列表异常: $e');
      return [];
    }
  }

  /// 更新用户信息
  Future<bool> updateUser(String userId, Map<String, dynamic> data) async {
    try {
      final response = await _apiClient.post(
        '/user.update',
        data: {
          'userId': userId,
          ...data,
        },
      );
      
      return response.statusCode == 200;
    } on DioException catch (e) {
      debugPrint('更新用户信息失败: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('更新用户信息异常: $e');
      return false;
    }
  }

  /// 删除用户
  Future<bool> removeUser(String userId) async {
    try {
      final response = await _apiClient.post(
        '/user.remove',
        data: {'userId': userId},
      );
      
      return response.statusCode == 200;
    } on DioException catch (e) {
      debugPrint('删除用户失败: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('删除用户异常: $e');
      return false;
    }
  }

  /// 生成 API Token
  Future<String?> generateToken(String name) async {
    try {
      final response = await _apiClient.post(
        '/user.generateToken',
        data: {'name': name},
      );
      
      if (response.statusCode == 200 && response.data != null) {
        return response.data['token'] as String?;
      }
      return null;
    } on DioException catch (e) {
      debugPrint('生成 Token 失败: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('生成 Token 异常: $e');
      return null;
    }
  }

  /// 删除 API Key
  Future<bool> deleteApiKey(String apiKeyId) async {
    try {
      final response = await _apiClient.post(
        '/user.deleteApiKey',
        data: {'apiKeyId': apiKeyId},
      );
      
      return response.statusCode == 200;
    } on DioException catch (e) {
      debugPrint('删除 API Key 失败: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('删除 API Key 异常: $e');
      return false;
    }
  }

  /// 创建 API Key
  Future<ApiKeyModel?> createApiKey(String name) async {
    try {
      final response = await _apiClient.post(
        '/user.createApiKey',
        data: {'name': name},
      );
      
      if (response.statusCode == 200 && response.data != null) {
        return ApiKeyModel.fromJson(response.data as Map<String, dynamic>);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('创建 API Key 失败: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('创建 API Key 异常: $e');
      return null;
    }
  }

  /// 获取服务器指标
  /// 
  /// 根据 API 文档: https://dokploy.apifox.cn/
  /// 使用 user.getServerMetrics 接口获取服务器实时指标
  Future<ServerStatsModel?> getServerMetrics() async {
    try {
      final response = await _apiClient.get('/user.getServerMetrics');
      
      if (response.statusCode == 200 && response.data != null) {
        return ServerStatsModel.fromJson(response.data as Map<String, dynamic>);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('获取服务器指标失败: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('获取服务器指标异常: $e');
      return null;
    }
  }
}

