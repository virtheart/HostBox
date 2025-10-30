import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Dokploy API 客户端
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  late final Dio _dio;

  factory ApiClient() {
    return _instance;
  }

  ApiClient._internal() {
    final baseUrl = dotenv.env['DOKPLOY_API_URL'] ?? 'https://panel.virtheart.com/api';
    final apiKey = dotenv.env['DOKPLOY_API_KEY'] ?? '';

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
        },
      ),
    );

    // 添加拦截器用于日志（只记录响应和错误）
    _dio.interceptors.add(
      LogInterceptor(
        request: false,           // 不记录请求
        requestHeader: false,     // 不记录请求头
        requestBody: false,       // 不记录请求体
        responseBody: true,       // 记录响应体
        responseHeader: false,    // 不记录响应头
        error: true,              // 记录错误
        logPrint: (obj) => debugPrint(obj.toString()), // 使用debugPrint输出
      ),
    );
  }

  Dio get dio => _dio;

  /// GET 请求
  Future<Response> get(String path, {Map<String, dynamic>? params}) async {
    return await _dio.get(path, queryParameters: params);
  }

  /// POST 请求
  Future<Response> post(String path, {dynamic data}) async {
    return await _dio.post(path, data: data);
  }

  /// PUT 请求
  Future<Response> put(String path, {dynamic data}) async {
    return await _dio.put(path, data: data);
  }

  /// DELETE 请求
  Future<Response> delete(String path, {dynamic data}) async {
    return await _dio.delete(path, data: data);
  }
}

