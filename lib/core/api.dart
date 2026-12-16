import 'dart:convert';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';

import 'models.dart';

/// 登录成功后拿到的东西：会话令牌（存下来，之后每次请求用它当 Bearer）、
/// 账号名和角色。令牌 7 天有效，过期后需要在服务器设置里重新登录。
class LoginSession {
  const LoginSession({
    required this.token,
    required this.username,
    required this.role,
    this.expiresAt,
  });

  final String token;
  final String username;
  final String role;

  /// 令牌到期时间；老版本面板不返回，这时是 null。
  final DateTime? expiresAt;
}

/// 接口出错时带上后端给的中文提示，页面直接显示。
class ApiException implements Exception {
  const ApiException(this.message, {this.status});

  final String message;

  /// HTTP 状态码；网络层失败（断网、超时）时为 null。
  final int? status;

  /// 鉴权失败：没登录或登录过期。页面要给出"重新登录"的出路，而不是"检查网络"。
  bool get isAuth => status == 401 || status == 403;

  @override
  String toString() => message;
}

/// 面板接口的薄封装：dio 负责连接、超时和统一错误，这里只描述有哪些接口。
class HostboxApi {
  HostboxApi(String address, this.token) : base = _normalize(address) {
    _dio = Dio(
      BaseOptions(
        baseUrl: '$base/api/v1',
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 20),
        responseType: ResponseType.json,
        // 跟随重定向会把登录令牌带到别的域名上，关掉。
        followRedirects: false,
        validateStatus: (code) => code != null && code < 400,
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          options.headers['Accept'] = 'application/json';
          // 「登录设备」列表靠它认出是手机 App，而不是某个浏览器。
          options.headers['User-Agent'] = _userAgent;
          handler.next(options);
        },
      ),
    );
  }

  final String base;

  static final String _userAgent = 'HostBox/0.1.0 (${_osName()})';

  static String _osName() {
    switch (Platform.operatingSystem) {
      case 'ios':
        return 'iOS';
      case 'android':
        return 'Android';
      case 'macos':
        return 'macOS';
      default:
        return Platform.operatingSystem;
    }
  }

  /// 会话令牌；登录前是空串，那时只会调 /auth/login。
  final String token;
  late final Dio _dio;

  /// 用账号密码登录拿令牌。地址、账号、密码都由用户在「添加服务器」里填。
  static Future<LoginSession> login(
    String address,
    String username,
    String password,
  ) async {
    final api = HostboxApi(address, '');
    final data =
        await api._send(
              'POST',
              '/auth/login',
              body: {'username': username.trim(), 'password': password},
            )
            as Map;
    final token = '${data['token'] ?? ''}';
    if (token.isEmpty) {
      throw const ApiException('服务器没有返回登录令牌，请检查面板版本');
    }
    return LoginSession(
      token: token,
      username: '${data['username'] ?? username}',
      role: '${data['role'] ?? ''}',
      expiresAt: _expiryOf(data),
    );
  }

  static DateTime? _expiryOf(Map data) {
    final v = data['expiresAt'];
    final secs = v is num ? v.toInt() : int.tryParse('$v');
    if (secs == null || secs <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(secs * 1000);
  }

  /// 换一张新令牌：旧令牌还没过期才能换，换完有效期重新算 7 天。
  Future<LoginSession> refresh() async {
    final data = await _send('POST', '/auth/refresh') as Map;
    final next = '${data['token'] ?? ''}';
    if (next.isEmpty) {
      throw const ApiException('服务器没有返回新的登录令牌，请检查面板版本');
    }
    return LoginSession(
      token: next,
      username: '${data['username'] ?? ''}',
      role: '${data['role'] ?? ''}',
      expiresAt: _expiryOf(data),
    );
  }

  /// 接受 `https://panel.example.com`、`http://1.2.3.4:7170`，也接受不带协议的地址。
  static String _normalize(String address) {
    var a = address.trim();
    if (a.isEmpty) return '';
    if (!a.contains('://')) a = 'https://$a';
    a = a.replaceFirst(RegExp(r'/api/v1.*$'), '');
    return a.replaceFirst(RegExp(r'/+$'), '');
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Duration? receiveTimeout,
  }) async {
    Response<dynamic> res;
    try {
      res = await _dio.request<dynamic>(
        path,
        data: body,
        options: Options(method: method, receiveTimeout: receiveTimeout),
      );
    } on DioException catch (e) {
      throw _translate(e);
    }
    return res.data;
  }

  /// 把 dio 的异常翻成用户看得懂的一句话；后端有中文 error 时优先用它。
  ApiException _translate(DioException e) {
    final data = e.response?.data;
    final code = e.response?.statusCode;
    if (data is Map && data['error'] != null) {
      return ApiException('${data['error']}', status: code);
    }
    if (code == 401) {
      return const ApiException('登录已过期，请在服务器设置里重新输入密码登录', status: 401);
    }
    if (code == 403) {
      return const ApiException('当前账号没有权限做这件事', status: 403);
    }
    if (code != null) return ApiException('请求失败（$code）', status: code);
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException('服务器响应超时，请稍后再试');
      case DioExceptionType.badCertificate:
        return const ApiException('证书校验失败，请检查面板域名和证书');
      case DioExceptionType.cancel:
        return const ApiException('请求已取消');
      case DioExceptionType.connectionError:
        return const ApiException('连不上服务器，请检查地址、网络，或者面板是否在运行');
      default:
        return const ApiException('网络请求失败，请稍后再试');
    }
  }

  Future<ServerInfo> systemInfo() async => ServerInfo.fromJson(
    Map<String, dynamic>.from(await _send('GET', '/system/info') as Map),
  );

  Future<Overview> overview() async => Overview.fromJson(
    Map<String, dynamic>.from(await _send('GET', '/overview') as Map),
  );

  Future<List<ProjectSummary>> projects() async {
    final data = await _send('GET', '/projects') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ProjectSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<ProjectDetail> project(int id) async => ProjectDetail.fromJson(
    Map<String, dynamic>.from(await _send('GET', '/projects/$id') as Map),
  );

  Future<ProjectSummary> createProject(
    String name,
    String title, {
    String env = 'dev',
  }) async => ProjectSummary.fromJson(
    Map<String, dynamic>.from(
      await _send(
        'POST',
        '/projects',
        body: {'name': name, 'title': title, 'env': env},
      ) as Map,
    ),
  );

  /// 改显示名称或环境；传空字符串表示不改。
  Future<void> updateProject(int id, {String title = '', String env = ''}) =>
      _send('PATCH', '/projects/$id', body: {'title': title, 'env': env});

  Future<ProjectDetail> saveGraph(int id, Map<String, dynamic> graph) async =>
      ProjectDetail.fromJson(
        Map<String, dynamic>.from(
          await _send('PUT', '/projects/$id/graph', body: graph) as Map,
        ),
      );

  Future<ProjectDetail> saveCompose(int id, String compose) async =>
      ProjectDetail.fromJson(
        Map<String, dynamic>.from(
          await _send('PUT', '/projects/$id/compose', body: {'compose': compose})
              as Map,
        ),
      );

  Future<List<DeployRecord>> projectDeploys(int id, {int limit = 30}) async {
    final data = await _send('GET', '/projects/$id/deploys?limit=$limit') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => DeployRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Job> rollbackProject(int id, int deployId) async => Job.fromJson(
    Map<String, dynamic>.from(
      await _send(
            'POST',
            '/projects/$id/rollback',
            body: {'deployId': deployId},
          )
          as Map,
    ),
  );

  Future<Job> deploy(int id) async => Job.fromJson(
    Map<String, dynamic>.from(
      await _send('POST', '/projects/$id/deploy') as Map,
    ),
  );

  Future<Job> stop(int id) async => Job.fromJson(
    Map<String, dynamic>.from(await _send('POST', '/projects/$id/stop') as Map),
  );

  Future<Job> restartProject(int id) async => Job.fromJson(
    Map<String, dynamic>.from(
      await _send('POST', '/projects/$id/restart') as Map,
    ),
  );

  Future<Job> upgradeProject(int id) async => Job.fromJson(
    Map<String, dynamic>.from(
      await _send('POST', '/projects/$id/upgrade') as Map,
    ),
  );

  Future<void> deleteProject(int id) => _send('DELETE', '/projects/$id');

  Future<Map<String, dynamic>> stopAllProjects() async =>
      Map<String, dynamic>.from(
        await _send('POST', '/projects/stop-all') as Map,
      );

  Future<Map<String, dynamic>> deleteAllProjects() async =>
      Map<String, dynamic>.from(
        await _send('POST', '/projects/delete-all', body: {'confirm': true})
            as Map,
      );

  Future<Map<String, dynamic>> stopAllContainers() async =>
      Map<String, dynamic>.from(
        await _send('POST', '/containers/stop-all') as Map,
      );

  Future<Map<String, dynamic>> removeAllContainers({
    bool stoppedOnly = false,
    bool force = false,
  }) async => Map<String, dynamic>.from(
    await _send(
          'POST',
          '/containers/remove-all',
          body: {
            'confirm': true,
            'stoppedOnly': stoppedOnly,
            'force': force,
          },
        )
        as Map,
  );

  Future<Job> job(String id) async => Job.fromJson(
    Map<String, dynamic>.from(await _send('GET', '/jobs/$id') as Map),
  );

  Future<List<String>> logs(int projectId, String service) async {
    final data = await _send(
      'GET',
      '/projects/$projectId/logs?service=${Uri.encodeQueryComponent(service)}&tail=200',
    ) as Map;
    return (data['lines'] as List? ?? const []).map((e) => '$e').toList();
  }

  /// 在项目的某个服务容器里执行一条命令，返回输出。
  Future<String> execProject(
    int projectId, {
    required String service,
    required String command,
  }) async {
    final data =
        await _send(
              'POST',
              '/projects/$projectId/exec',
              body: {'service': service, 'command': command},
              receiveTimeout: const Duration(minutes: 2),
            )
            as Map;
    return '${data['output'] ?? ''}';
  }

  /// 读某个数据库服务的密码（存在项目 .env 里），只有数据库节点能查。
  Future<String> projectPassword(int projectId, String service) async {
    final data =
        await _send(
              'GET',
              '/projects/$projectId/password?service=${Uri.encodeQueryComponent(service)}',
            )
            as Map;
    return '${data['password'] ?? ''}';
  }

  /// 检查更新：后端去拉更新源比对版本，没配更新源时 configured=false。
  Future<UpdateInfo> updateInfo() async => UpdateInfo.fromJson(
    Map<String, dynamic>.from(await _send('GET', '/system/update') as Map),
  );

  /// 触发面板在线升级：后端下载并替换可执行文件后重启自身。
  Future<Map<String, dynamic>> upgradePanel() async => Map<String, dynamic>.from(
    await _send(
          'POST',
          '/system/upgrade',
          body: const <String, dynamic>{},
          receiveTimeout: const Duration(minutes: 5),
        )
        as Map,
  );

  /// 当服务器仍运行旧版本（未内置默认更新源）时，App 直接向平台查询最新版本。
  static Future<UpdateInfo?> checkPlatformUpdate({
    required String currentVersion,
    String arch = 'amd64',
  }) async {
    final normalizedArch = arch.trim().isEmpty ? 'amd64' : arch.trim();
    try {
      final res = await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 8),
        ),
      ).get<dynamic>(
        'https://hostbox.virtheart.com/api/updates/latest',
        queryParameters: {'arch': normalizedArch},
      );
      if (res.data is! Map) return null;
      final m = Map<String, dynamic>.from(res.data as Map);
      final latest = '${m['version'] ?? m['latest'] ?? ''}'.trim();
      final dlRaw = '${m['url'] ?? m['downloadUrl'] ?? ''}'.trim();
      final url = dlRaw.startsWith('/')
          ? 'https://hostbox.virtheart.com$dlRaw'
          : dlRaw;
      return UpdateInfo(
        configured: true,
        usingDefault: true,
        current: currentVersion,
        latest: latest,
        notes: '${m['notes'] ?? ''}'.trim(),
        url: url,
        sha256: '${m['sha256'] ?? ''}'.trim(),
        size: (m['size'] as num?)?.toInt() ?? 0,
        arch: normalizedArch,
        available: isNewerSemver(latest, currentVersion),
        canUpgrade: false,
        fromPlatformFallback: true,
      );
    } catch (_) {
      return null;
    }
  }

  /// 检查更新并在旧版面板未配置更新源时自动回退到平台官方源比对。
  Future<UpdateInfo> checkUpdateWithFallback({ServerInfo? server}) async {
    final info = await updateInfo();
    if (info.configured) return info;
    final sys = server ?? await systemInfo();
    final fallback = await checkPlatformUpdate(
      currentVersion: sys.version,
      arch: sys.arch,
    );
    return fallback ?? info;
  }

  /// 保存更新源；传空字符串表示恢复默认官方更新源。
  Future<void> setUpdateSource(String manifest) =>
      _send('PUT', '/system/update', body: {'manifest': manifest});

  /// 重启面板服务，几秒后面板重新可用。
  Future<void> restartPanel() =>
      _send('POST', '/system/restart', body: const <String, dynamic>{});

  /// 操作记录，最新的在前。
  Future<List<AuditEntry>> audit({int limit = 200}) async {
    final data = await _send('GET', '/audit?limit=$limit') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => AuditEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// 项目目录下的一层条目；path 为空表示项目根目录。
  Future<List<ProjectFile>> projectFiles(int id, String path) async {
    final data =
        await _send(
              'GET',
              '/projects/$id/files?path=${Uri.encodeQueryComponent(path)}',
            )
            as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ProjectFile.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// 读一个文本文件；后端限制在项目目录内、单文件 2MB。
  Future<String> readProjectFile(int id, String path) async {
    final data =
        await _send(
              'GET',
              '/projects/$id/files/read?path=${Uri.encodeQueryComponent(path)}',
            )
            as Map;
    return '${data['content'] ?? ''}';
  }

  Future<void> writeProjectFile(int id, String path, String content) => _send(
    'PUT',
    '/projects/$id/files/write',
    body: {'path': path, 'content': content},
  );

  Future<List<ContainerInfo>> containers({bool all = true}) async {
    final data =
        await _send('GET', '/containers?all=${all ? '1' : '0'}') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ContainerInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// 一次拿全部容器的实时占用，列表页定时刷新用，别为每个容器单独发请求。
  Future<Map<String, ContainerStat>> containerStats({bool all = true}) async {
    final data =
        await _send('GET', '/containers/stats?all=${all ? '1' : '0'}') as Map;
    final out = <String, ContainerStat>{};
    for (final e in (data['items'] as List? ?? const []).whereType<Map>()) {
      final stat = ContainerStat.fromJson(Map<String, dynamic>.from(e));
      out[stat.id] = stat;
    }
    return out;
  }

  Future<void> containerAction(String id, String action) async {
    await _send('POST', '/containers/$id/$action');
  }

  Future<List<DockerImage>> images() async {
    final data = await _send('GET', '/images') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => DockerImage.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// 拉取镜像。镜像可能有几百 MB，单独放宽接收超时，别让 20 秒把它掐断。
  Future<void> pullImage(String ref) async {
    await _send(
      'POST',
      '/images/pull',
      body: {'ref': ref},
      receiveTimeout: const Duration(minutes: 10),
    );
  }

  Future<void> removeImage(String id) async {
    await _send('DELETE', '/images/$id');
  }

  /// 清理悬空镜像，返回释放的字节数。
  Future<int> pruneImages() async {
    final data = await _send('POST', '/images/prune') as Map;
    return (data['reclaimed'] as num?)?.toInt() ?? 0;
  }

  /// 容器详情：配置、实时占用和最近日志。
  Future<Map<String, dynamic>> containerDetail(String id) async =>
      Map<String, dynamic>.from(await _send('GET', '/containers/$id') as Map);

  /// 按原配置重建容器：名字、端口、挂载、网络别名都保留，换掉运行实例。
  Future<void> recreateContainer(String id) async {
    await _send(
      'POST',
      '/containers/$id/recreate',
      receiveTimeout: const Duration(minutes: 2),
    );
  }

  /// 改容器的环境变量或挂载：这两项 Docker 不能热改，后端会按原配置重建，
  /// 名字、端口、网络别名都保留。传 null 的那一项保持不动。
  Future<void> updateContainerConfig(
    String id, {
    List<Map<String, String>>? env,
    List<String>? binds,
  }) async {
    final body = <String, dynamic>{};
    if (env != null) body['env'] = env;
    if (binds != null) body['binds'] = binds;
    await _send(
      'PUT',
      '/containers/$id/config',
      body: body,
      receiveTimeout: const Duration(minutes: 2),
    );
  }

  /// 删除容器，force 为真时连运行中的一起删。
  Future<void> deleteContainer(String id) async {
    await _send('DELETE', '/containers/$id?force=1');
  }

  /// 重新读容器日志，tail 控制行数。
  Future<List<String>> containerLogs(String id, {int tail = 200}) async {
    final data = await _send('GET', '/containers/$id/logs?tail=$tail') as Map;
    return (data['lines'] as List? ?? const []).map((e) => '$e').toList();
  }

  /// Docker 守护进程配置（daemon.json 的受管字段 + 原文）。
  Future<DockerConf> dockerConfig() async => DockerConf.fromJson(
    Map<String, dynamic>.from(await _send('GET', '/docker/config') as Map),
  );

  /// 保存 Docker 配置：后端会备份、校验并重启 Docker，失败会自动还原。
  /// 返回备份文件路径（可能为空）。
  Future<String?> saveDockerConfig({
    required List<String> mirrors,
    required String logMaxSize,
    required String logMaxFile,
    required String dataRoot,
  }) async {
    final data = await _send(
      'PUT',
      '/docker/config',
      body: {
        'mirrors': mirrors,
        'logMaxSize': logMaxSize,
        'logMaxFile': logMaxFile,
        'dataRoot': dataRoot,
      },
      receiveTimeout: const Duration(seconds: 90),
    ) as Map;
    return (data['backup'] as String?)?.trim().isEmpty == true
        ? null
        : data['backup'] as String?;
  }

  /// 邮件通知配置；密码和平台令牌不回传。
  Future<({EmailConf conf, bool hasPassword, bool hasPlatformToken})>
  emailConfig() async {
    final data = Map<String, dynamic>.from(
      await _send('GET', '/settings/email') as Map,
    );
    return (
      conf: EmailConf.fromJson(
        Map<String, dynamic>.from(data['config'] as Map? ?? const {}),
      ),
      hasPassword: data['hasPassword'] == true,
      hasPlatformToken: data['hasPlatformToken'] == true,
    );
  }

  Future<void> saveEmailConfig(EmailConf conf) async {
    await _send('PUT', '/settings/email', body: conf.toJson());
  }

  /// 发一封测试邮件，返回收件地址。
  Future<String> testEmail(String to) async {
    final data = await _send(
      'POST',
      '/settings/email/test',
      body: {'to': to},
      receiveTimeout: const Duration(seconds: 40),
    ) as Map;
    return '${data['to'] ?? to}';
  }

  /// 告警规则 + 三个指标的实时值。
  Future<({AlertConf conf, Map<String, AlertLive> live})> alerts() async {
    final data = Map<String, dynamic>.from(
      await _send('GET', '/settings/alerts') as Map,
    );
    final live = <String, AlertLive>{};
    final rawLive = data['live'];
    if (rawLive is Map) {
      rawLive.forEach((k, v) {
        if (v is Map) {
          live['$k'] = AlertLive.fromJson(Map<String, dynamic>.from(v));
        }
      });
    }
    return (conf: AlertConf.fromJson(data), live: live);
  }

  /// 超阈回看：最近区间里连续超过告警线的时段，最新的在前。
  Future<({List<AlertWindow> items, int samples})> alertHistory(
    String range,
  ) async {
    final data = Map<String, dynamic>.from(
      await _send('GET', '/settings/alerts/history?range=$range') as Map,
    );
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => AlertWindow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return (
      items: items,
      samples: (data['samples'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> saveAlerts(AlertConf conf) async {
    await _send('PUT', '/settings/alerts', body: conf.toJson());
  }

  /// 向已启用的通道发一条测试告警，返回每条的发送结果。
  Future<({List<String> sent, List<String> failed})> testAlerts() async {
    final data = await _send(
      'POST',
      '/settings/alerts/test',
      body: const {},
      receiveTimeout: const Duration(seconds: 40),
    ) as Map;
    return (
      sent: (data['sent'] as List? ?? const []).map((e) => '$e').toList(),
      failed: (data['failed'] as List? ?? const []).map((e) => '$e').toList(),
    );
  }

  Future<List<DomainInfo>> domains() async {
    final data = await _send('GET', '/domains') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => DomainInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// 域名访问量：按域名汇总 + 最近 5 分钟的原始请求。
  Future<({List<HostTraffic> items, int total, List<AccessLine> recent})>
  domainTraffic(String range) async {
    final data = await _send('GET', '/domains/traffic?range=$range') as Map;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => HostTraffic.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final recent = (data['recent'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => AccessLine.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return (items: items, total: (data['total'] as num?)?.toInt() ?? 0, recent: recent);
  }

  Future<void> deleteDomain(int id) async {
    await _send('DELETE', '/domains/$id');
  }

  /// 绑定域名；解析未指向本机时返回 needForce=true，由用户确认是否强制绑定。
  Future<
    ({DomainInfo? item, bool needForce, String? message, String? serverIp})
  >
  createDomain({
    required String host,
    required int projectId,
    required String service,
    required int port,
    bool force = false,
  }) async {
    try {
      final res = await _dio.request<dynamic>(
        '/domains',
        data: {
          'host': host,
          'projectId': projectId,
          'service': service,
          'port': port,
          'force': force,
        },
        options: Options(method: 'POST'),
      );
      final data = Map<String, dynamic>.from(res.data as Map? ?? const {});
      return (
        item: DomainInfo.fromJson(
          Map<String, dynamic>.from(data['item'] as Map? ?? const {}),
        ),
        needForce: false,
        message: null,
        serverIp: null,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 422 && e.response?.data is Map) {
        final d = Map<String, dynamic>.from(e.response!.data as Map);
        if (d['needForce'] == true) {
          return (
            item: null,
            needForce: true,
            message: '${d['error'] ?? '域名尚未解析到本机'}',
            serverIp: '${d['serverIp'] ?? ''}',
          );
        }
      }
      throw _translate(e);
    }
  }

  /// 拉取应用商店模板列表；如果面板还是旧版本（404），降级直接从官网拉模板目录并标记。
  Future<
    ({
      List<String> categories,
      List<StoreAppTemplate> items,
      bool panelUnsupported,
    })
  >
  storeApps({String category = '', String q = ''}) async {
    try {
      final res = await _dio.request<dynamic>(
        '/store/apps',
        queryParameters: {
          if (category.isNotEmpty) 'category': category,
          if (q.isNotEmpty) 'q': q,
        },
        options: Options(method: 'GET'),
      );
      final data = Map<String, dynamic>.from(res.data as Map? ?? const {});
      return (
        categories: (data['categories'] as List? ?? const [])
            .map((e) => '$e')
            .toList(),
        items: (data['items'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => StoreAppTemplate.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        panelUnsupported: false,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        final fallback = await Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 15),
          ),
        ).get<dynamic>(
          'https://hostbox.virtheart.com/api/apps',
          queryParameters: {
            if (category.isNotEmpty) 'category': category,
            if (q.isNotEmpty) 'q': q,
          },
        );
        final data = Map<String, dynamic>.from(
          fallback.data as Map? ?? const {},
        );
        return (
          categories: (data['categories'] as List? ?? const [])
              .map((e) => '$e')
              .toList(),
          items: (data['items'] as List? ?? const [])
              .whereType<Map>()
              .map(
                (e) => StoreAppTemplate.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList(),
          panelUnsupported: true,
        );
      }
      throw _translate(e);
    }
  }

  Future<({ProjectSummary project, Job? job})> installStoreApp({
    required String templateId,
    String version = '',
    int? targetProjectId,
    String projectName = '',
    String title = '',
    String env = 'prod',
    required Map<String, String> params,
    bool deploy = true,
    bool pinned = false,
    Map<String, String>? componentVersions,
    Map<String, bool>? pinnedComponents,
  }) async {
    final data = Map<String, dynamic>.from(
      await _send(
        'POST',
        '/store/install',
        body: {
          'templateId': templateId,
          if (version.isNotEmpty) 'version': version,
          if (targetProjectId != null && targetProjectId > 0)
            'targetProjectId': targetProjectId,
          if (projectName.isNotEmpty) 'projectName': projectName,
          if (title.isNotEmpty) 'title': title,
          if (targetProjectId == null || targetProjectId <= 0) 'env': env,
          'params': params,
          'deploy': deploy,
          'pinned': pinned,
          if (componentVersions != null && componentVersions.isNotEmpty)
            'componentVersions': componentVersions,
          if (pinnedComponents != null && pinnedComponents.isNotEmpty)
            'pinnedComponents': pinnedComponents,
        },
        receiveTimeout: const Duration(seconds: 60),
      ) as Map,
    );
    return (
      project: ProjectSummary.fromJson(
        Map<String, dynamic>.from(data['project'] as Map? ?? const {}),
      ),
      job: data['job'] is Map
          ? Job.fromJson(Map<String, dynamic>.from(data['job'] as Map))
          : null,
    );
  }

  /// 检查应用商店安装的模板是否有新版本可升级。
  Future<StoreUpdateInfo> projectStoreUpdate(int id) async =>
      StoreUpdateInfo.fromJson(
        Map<String, dynamic>.from(
          await _send('GET', '/projects/$id/store-update') as Map,
        ),
      );

  /// 更新应用商店项目的版本固定开关（全局及分组件）。
  Future<void> updateStorePin(
    int id, {
    bool? pinned,
    Map<String, bool>? pinnedComponents,
  }) => _send(
    'PATCH',
    '/projects/$id/store-pin',
    body: {
      if (pinned != null) 'pinned': pinned,
      if (pinnedComponents != null) 'pinnedComponents': pinnedComponents,
    },
  );

  /// 升级应用商店模板：默认在升级前自动备份配置与 Docker 数据卷。
  Future<Job> upgradeStoreApp(
    int id, {
    String targetVersion = '',
    bool backup = true,
    Map<String, String>? params,
    Map<String, String>? componentVersions,
  }) async => Job.fromJson(
    Map<String, dynamic>.from(
      await _send(
            'POST',
            '/projects/$id/store-upgrade',
            body: {
              if (targetVersion.isNotEmpty) 'targetVersion': targetVersion,
              'backup': backup,
              if (params != null && params.isNotEmpty) 'params': params,
              if (componentVersions != null && componentVersions.isNotEmpty)
                'componentVersions': componentVersions,
            },
          )
          as Map,
    ),
  );

  Future<List<NotificationInfo>> notifications() async {
    final page = await notificationsPage();
    return page.items;
  }

  /// 按类型和"只看未读"取通知，顺带拿到各类型的总数与未读数。
  Future<
    ({List<NotificationInfo> items, int unread, NotificationCounts counts})
  >
  notificationsPage({String kind = '', bool unreadOnly = false}) async {
    final qs = <String>[
      if (kind.isNotEmpty) 'kind=$kind',
      if (unreadOnly) 'unread=1',
    ];
    final path = qs.isEmpty ? '/notifications' : '/notifications?${qs.join('&')}';
    final data = await _send('GET', path) as Map;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => NotificationInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final rawCounts = data['counts'];
    return (
      items: items,
      unread: (data['unread'] as num?)?.toInt() ?? 0,
      counts: rawCounts is Map
          ? NotificationCounts.fromJson(Map<String, dynamic>.from(rawCounts))
          : const NotificationCounts(),
    );
  }

  Future<void> markNotificationRead(int id) async {
    await _send('POST', '/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _send('POST', '/notifications/read-all');
  }

  Future<void> markNotificationUnread(int id) async {
    await _send('POST', '/notifications/$id/unread');
  }

  /// 在容器里执行一条 sh 命令，返回输出（后端一次性执行，不是交互式终端）。
  Future<String> execContainer(String id, String command) async {
    final data = await _send(
      'POST',
      '/containers/$id/exec',
      body: <String, dynamic>{'command': command},
      receiveTimeout: const Duration(seconds: 60),
    ) as Map;
    return '${data['output'] ?? ''}';
  }

  /// AI 助手配置：config 里的 apiKey 永远是空的，hasKey 表示服务端是否已存。
  Future<({AiConfig config, bool hasKey})> aiSettings() async {
    final data = await _send('GET', '/settings/assistant') as Map;
    final cfg = data['config'];
    return (
      config: cfg is Map
          ? AiConfig.fromJson(Map<String, dynamic>.from(cfg))
          : AiConfig(),
      hasKey: data['hasKey'] == true,
    );
  }

  Future<({AiConfig config, bool hasKey})> saveAiSettings(
    AiConfig cfg,
  ) async {
    final data = await _send(
      'PUT',
      '/settings/assistant',
      body: cfg.toJson(),
    ) as Map;
    final out = data['config'];
    return (
      config: out is Map
          ? AiConfig.fromJson(Map<String, dynamic>.from(out))
          : AiConfig(),
      hasKey: data['hasKey'] == true,
    );
  }

  /// 用当前保存的 Key 发一句最短的话，返回模型的回复。
  Future<String> testAi() async {
    final data = await _send(
      'POST',
      '/settings/assistant/test',
      body: const <String, dynamic>{},
      receiveTimeout: const Duration(seconds: 70),
    ) as Map;
    return '${data['reply'] ?? ''}';
  }

  /// 修改内置管理员的登录密码，必须带上原密码。
  Future<void> changePassword(String oldPassword, String newPassword) async {
    await _send('POST', '/settings/password', body: <String, dynamic>{
      'oldPassword': oldPassword,
      'newPassword': newPassword,
    });
  }

  /// 账号正在哪些设备上登录着。
  Future<List<DeviceSession>> sessions() async {
    final data = await _send('GET', '/settings/sessions') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => DeviceSession.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// 让某一台设备退出登录（当前设备除外，那个用退出登录）。
  Future<void> revokeSession(String id) =>
      _send('DELETE', '/settings/sessions/${Uri.encodeComponent(id)}');

  /// 一次退掉除当前设备以外的所有会话。
  Future<void> revokeOtherSessions() =>
      _send('POST', '/settings/sessions/revoke-others');

  /// 在另一台服务器上装一套 HostBox：传 IP、SSH 密码和要建的管理员账号。
  Future<ProvisionJob> startProvision({
    required String host,
    required int sshPort,
    required String sshUser,
    required String sshPassword,
    required int panelPort,
    required String adminUser,
    required String adminPassword,
    String mirrorMode = 'auto',
    String serviceName = '',
    String domain = '',
    String email = '',
  }) async {
    final data = await _send(
      'POST',
      '/servers/provision',
      body: {
        'host': host,
        'sshPort': sshPort,
        'sshUser': sshUser,
        'sshPassword': sshPassword,
        'panelPort': panelPort,
        'adminUser': adminUser,
        'adminPassword': adminPassword,
        'mirrorMode': mirrorMode,
        if (serviceName.isNotEmpty) 'serviceName': serviceName,
        if (domain.isNotEmpty) 'domain': domain,
        if (email.isNotEmpty) 'email': email,
      },
    );
    return ProvisionJob.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// 安装进度；装 Docker 可能要几分钟，读超时放宽。
  Future<ProvisionJob> provisionJob(String id) async {
    final data = await _send(
      'GET',
      '/servers/provision/${Uri.encodeComponent(id)}',
      receiveTimeout: const Duration(seconds: 30),
    );
    return ProvisionJob.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<ProvisionJob> verifyProvision(String id) async {
    final data = await _send(
      'POST',
      '/servers/provision/${Uri.encodeComponent(id)}/verify',
    );
    return ProvisionJob.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> cancelProvision(String id) =>
      _send('POST', '/servers/provision/${Uri.encodeComponent(id)}/cancel');

  /// 团队成员：owner 是内置管理员，items 是子账号。
  Future<({List<MemberInfo> items, String owner, bool canWrite})>
  members() async {
    final data = await _send('GET', '/settings/members') as Map;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => MemberInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return (
      items: items,
      owner: '${data['owner'] ?? ''}',
      canWrite: data['canWrite'] == true,
    );
  }

  Future<void> createMember(String username, String password, String role) async {
    await _send('POST', '/settings/members', body: <String, dynamic>{
      'username': username,
      'password': password,
      'role': role,
    });
  }

  Future<void> deleteMember(String username) async {
    await _send('DELETE', '/settings/members/${Uri.encodeComponent(username)}');
  }

  Future<void> resetMemberPassword(String username, String password) async {
    await _send(
      'PUT',
      '/settings/members/${Uri.encodeComponent(username)}/password',
      body: <String, dynamic>{'password': password},
    );
  }

  /// 下载整站备份（tar.gz 字节），App 侧落盘后交给系统分享。
  /// 备份里含项目目录、证书与数据库，体积可能上百 MB，超时要放宽。
  Future<List<int>> downloadBackup({
    void Function(int received, int total)? onProgress,
  }) async {
    try {
      final res = await _dio.request<List<int>>(
        '/backup',
        options: Options(
          method: 'GET',
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 5),
        ),
        onReceiveProgress: onProgress,
      );
      return res.data ?? const [];
    } on DioException catch (e) {
      throw _translate(e);
    }
  }

  /// 上传备份包恢复。服务端解包校验通过后，重启面板才生效。
  Future<String> restoreBackup(String path) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(path, filename: 'hostbox-backup.tar.gz'),
    });
    try {
      final res = await _dio.request<dynamic>(
        '/backup/restore',
        data: form,
        options: Options(
          method: 'POST',
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
      final data = res.data;
      if (data is Map && data['message'] != null) return '${data['message']}';
      return '备份已导入';
    } on DioException catch (e) {
      throw _translate(e);
    }
  }

  /// 导出监控 CSV：返回原始字节，App 侧落盘后交给系统分享。
  Future<List<int>> exportMetrics(String range) async {
    try {
      final res = await _dio.request<List<int>>(
        '/monitor/export.csv?range=$range',
        options: Options(
          method: 'GET',
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      return res.data ?? const [];
    } on DioException catch (e) {
      throw _translate(e);
    }
  }

  Future<MonitorSeries> monitor({String range = '3h'}) async =>
      MonitorSeries.fromJson(
        Map<String, dynamic>.from(
          await _send('GET', '/monitor/series?range=$range') as Map,
        ),
      );

  Future<List<AiChat>> assistantChats() async {
    final data = await _send('GET', '/assistant/chats') as Map;
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => AiChat.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<AiChatDetail> assistantChat(String id) async => AiChatDetail.fromJson(
    Map<String, dynamic>.from(
      await _send('GET', '/assistant/chats/$id') as Map,
    ),
  );

  Future<void> deleteAssistantChat(String id) async =>
      _send('DELETE', '/assistant/chats/$id');

  /// 发起一轮对话（SSE），每收到一条事件就推给调用方，直到模型给出最终回答或等待确认。
  Stream<Map<String, dynamic>> assistantSend(
    String path,
    Map<String, Object?> body,
    CancelToken? cancelToken,
  ) async* {
    Response<ResponseBody> res;
    try {
      res = await _dio.post<ResponseBody>(
        path,
        data: body,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: {'Accept': 'text/event-stream'},
          // 流式响应要等模型慢慢输出，把接收超时放宽。
          receiveTimeout: const Duration(minutes: 3),
        ),
      );
    } on DioException catch (e) {
      throw _translate(e);
    }
    try {
      // 后端每条事件一行 `data: {...}`，按行解析即可；一条事件不会被拆到多行。
      await for (final line
          in res.data!.stream
              .cast<List<int>>()
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        if (!line.startsWith('data:')) continue;
        final raw = line.substring(5).trim();
        if (raw.isEmpty) continue;
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) yield decoded;
      }
    } on DioException catch (e) {
      throw _translate(e);
    }
  }
}
