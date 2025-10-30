import 'package:flutter/foundation.dart';
import 'api_client.dart';

/// 数据库服务
class DatabaseService {
  final ApiClient _apiClient;

  DatabaseService(this._apiClient);

  /// 获取 MySQL 详情
  Future<Map<String, dynamic>> getMysqlById(String mysqlId) async {
    try {
      final response = await _apiClient.get(
        '/mysql.one',
        params: {'mysqlId': mysqlId},
      );

      debugPrint('📦 MySQL 详情接口返回: ${response.data}');
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
      debugPrint('❌ 获取 MySQL 详情失败: $e');
      rethrow;
    }
  }

  /// 获取 PostgreSQL 详情
  Future<Map<String, dynamic>> getPostgresById(String postgresId) async {
    try {
      final response = await _apiClient.get(
        '/postgres.one',
        params: {'postgresId': postgresId},
      );

      debugPrint('📦 PostgreSQL 详情接口返回: ${response.data}');
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
      debugPrint('❌ 获取 PostgreSQL 详情失败: $e');
      rethrow;
    }
  }

  /// 获取 Redis 详情
  Future<Map<String, dynamic>> getRedisById(String redisId) async {
    try {
      final response = await _apiClient.get(
        '/redis.one',
        params: {'redisId': redisId},
      );

      debugPrint('📦 Redis 详情接口返回: ${response.data}');
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
      debugPrint('❌ 获取 Redis 详情失败: $e');
      rethrow;
    }
  }

  /// 获取 MongoDB 详情
  Future<Map<String, dynamic>> getMongoById(String mongoId) async {
    try {
      final response = await _apiClient.get(
        '/mongo.one',
        params: {'mongoId': mongoId},
      );

      debugPrint('📦 MongoDB 详情接口返回: ${response.data}');
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
      debugPrint('❌ 获取 MongoDB 详情失败: $e');
      rethrow;
    }
  }

  /// 获取 MariaDB 详情
  Future<Map<String, dynamic>> getMariadbById(String mariadbId) async {
    try {
      final response = await _apiClient.get(
        '/mariadb.one',
        params: {'mariadbId': mariadbId},
      );

      debugPrint('📦 MariaDB 详情接口返回: ${response.data}');
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
      debugPrint('❌ 获取 MariaDB 详情失败: $e');
      rethrow;
    }
  }

  // 通用操作方法

  /// 启动 MySQL
  Future<void> startMysql(String mysqlId) async {
    try {
      await _apiClient.post('/mysql.start', data: {'mysqlId': mysqlId});
    } catch (e) {
      debugPrint('❌ 启动 MySQL 失败: $e');
      rethrow;
    }
  }

  /// 停止 MySQL
  Future<void> stopMysql(String mysqlId) async {
    try {
      await _apiClient.post('/mysql.stop', data: {'mysqlId': mysqlId});
    } catch (e) {
      debugPrint('❌ 停止 MySQL 失败: $e');
      rethrow;
    }
  }

  /// 启动 PostgreSQL
  Future<void> startPostgres(String postgresId) async {
    try {
      await _apiClient.post('/postgres.start', data: {'postgresId': postgresId});
    } catch (e) {
      debugPrint('❌ 启动 PostgreSQL 失败: $e');
      rethrow;
    }
  }

  /// 停止 PostgreSQL
  Future<void> stopPostgres(String postgresId) async {
    try {
      await _apiClient.post('/postgres.stop', data: {'postgresId': postgresId});
    } catch (e) {
      debugPrint('❌ 停止 PostgreSQL 失败: $e');
      rethrow;
    }
  }

  /// 启动 Redis
  Future<void> startRedis(String redisId) async {
    try {
      await _apiClient.post('/redis.start', data: {'redisId': redisId});
    } catch (e) {
      debugPrint('❌ 启动 Redis 失败: $e');
      rethrow;
    }
  }

  /// 停止 Redis
  Future<void> stopRedis(String redisId) async {
    try {
      await _apiClient.post('/redis.stop', data: {'redisId': redisId});
    } catch (e) {
      debugPrint('❌ 停止 Redis 失败: $e');
      rethrow;
    }
  }

  /// 启动 MongoDB
  Future<void> startMongo(String mongoId) async {
    try {
      await _apiClient.post('/mongo.start', data: {'mongoId': mongoId});
    } catch (e) {
      debugPrint('❌ 启动 MongoDB 失败: $e');
      rethrow;
    }
  }

  /// 停止 MongoDB
  Future<void> stopMongo(String mongoId) async {
    try {
      await _apiClient.post('/mongo.stop', data: {'mongoId': mongoId});
    } catch (e) {
      debugPrint('❌ 停止 MongoDB 失败: $e');
      rethrow;
    }
  }

  /// 启动 MariaDB
  Future<void> startMariadb(String mariadbId) async {
    try {
      await _apiClient.post('/mariadb.start', data: {'mariadbId': mariadbId});
    } catch (e) {
      debugPrint('❌ 启动 MariaDB 失败: $e');
      rethrow;
    }
  }

  /// 停止 MariaDB
  Future<void> stopMariadb(String mariadbId) async {
    try {
      await _apiClient.post('/mariadb.stop', data: {'mariadbId': mariadbId});
    } catch (e) {
      debugPrint('❌ 停止 MariaDB 失败: $e');
      rethrow;
    }
  }
}

