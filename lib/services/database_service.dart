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
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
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
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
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
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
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
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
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
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
      rethrow;
    }
  }

  // 通用操作方法

  /// 启动 MySQL
  Future<void> startMysql(String mysqlId) async {
    try {
      await _apiClient.post('/mysql.start', data: {'mysqlId': mysqlId});
    } catch (e) {
      rethrow;
    }
  }

  /// 停止 MySQL
  Future<void> stopMysql(String mysqlId) async {
    try {
      await _apiClient.post('/mysql.stop', data: {'mysqlId': mysqlId});
    } catch (e) {
      rethrow;
    }
  }

  /// 启动 PostgreSQL
  Future<void> startPostgres(String postgresId) async {
    try {
      await _apiClient.post('/postgres.start', data: {'postgresId': postgresId});
    } catch (e) {
      rethrow;
    }
  }

  /// 停止 PostgreSQL
  Future<void> stopPostgres(String postgresId) async {
    try {
      await _apiClient.post('/postgres.stop', data: {'postgresId': postgresId});
    } catch (e) {
      rethrow;
    }
  }

  /// 启动 Redis
  Future<void> startRedis(String redisId) async {
    try {
      await _apiClient.post('/redis.start', data: {'redisId': redisId});
    } catch (e) {
      rethrow;
    }
  }

  /// 停止 Redis
  Future<void> stopRedis(String redisId) async {
    try {
      await _apiClient.post('/redis.stop', data: {'redisId': redisId});
    } catch (e) {
      rethrow;
    }
  }

  /// 启动 MongoDB
  Future<void> startMongo(String mongoId) async {
    try {
      await _apiClient.post('/mongo.start', data: {'mongoId': mongoId});
    } catch (e) {
      rethrow;
    }
  }

  /// 停止 MongoDB
  Future<void> stopMongo(String mongoId) async {
    try {
      await _apiClient.post('/mongo.stop', data: {'mongoId': mongoId});
    } catch (e) {
      rethrow;
    }
  }

  /// 启动 MariaDB
  Future<void> startMariadb(String mariadbId) async {
    try {
      await _apiClient.post('/mariadb.start', data: {'mariadbId': mariadbId});
    } catch (e) {
      rethrow;
    }
  }

  /// 停止 MariaDB
  Future<void> stopMariadb(String mariadbId) async {
    try {
      await _apiClient.post('/mariadb.stop', data: {'mariadbId': mariadbId});
    } catch (e) {
      rethrow;
    }
  }
}

