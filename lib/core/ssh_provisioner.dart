import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';
import 'package:dio/dio.dart';

import 'models.dart';

const defaultInstallScriptUrl = 'https://hostbox.virtheart.com/install.sh';

String shellQuote(String s) => "'${s.replaceAll("'", r"'\''")}'";

String stripAnsi(String s) => s.replaceAll(RegExp(r'\x1B\[[0-9;]*[a-zA-Z]'), '');

String normalizeDomain(String raw) {
  var s = raw.trim().toLowerCase();
  if (s.startsWith('https://')) {
    s = s.substring(8);
  } else if (s.startsWith('http://')) {
    s = s.substring(7);
  }
  while (s.endsWith('/')) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}

String resolveMirror(String mode, String region) {
  switch (mode.trim().toLowerCase()) {
    case 'cn':
      return 'cn';
    case 'global':
      return 'global';
  }
  if (region == 'CN' || region.isEmpty) {
    return 'cn';
  }
  return 'global';
}

String extractLastError(List<String> lines) {
  for (var i = lines.length - 1; i >= 0; i--) {
    final line = lines[i].trim();
    final idx = line.indexOf('错误：');
    if (idx != -1) {
      final msg = line.substring(idx + 3).trim();
      if (msg.isNotEmpty) return msg;
    }
  }
  for (var i = lines.length - 1; i >= 0; i--) {
    final line = lines[i].trim();
    if (line.isNotEmpty) return line;
  }
  return '安装脚本执行失败';
}

class SshProvisionRequest {
  const SshProvisionRequest({
    required this.host,
    this.sshPort = 22,
    this.sshUser = 'root',
    required this.sshPassword,
    this.panelPort = 7170,
    this.adminUser = 'admin',
    required this.adminPassword,
    this.mirrorMode = 'auto',
    this.serviceName = '',
    this.domain = '',
    this.email = '',
  });

  final String host;
  final int sshPort;
  final String sshUser;
  final String sshPassword;
  final int panelPort;
  final String adminUser;
  final String adminPassword;
  final String mirrorMode;
  final String serviceName;
  final String domain;
  final String email;
}

String _formatError(Object e) {
  final s = e.toString();
  if (s.startsWith('Exception: ')) return s.substring(11);
  if (s.startsWith('Bad state: ')) return s.substring(11);
  return s;
}

/// 手机端直连 SSH 在目标服务器上安装 HostBox，不依赖任何已有面板。
class SshProvisioner {
  SshProvisioner({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 15),
              followRedirects: true,
              validateStatus: (code) => code != null && code < 400,
            ),
          );

  final Dio _dio;

  SSHClient? _client;
  SSHSession? _activeSession;
  bool _cancelled = false;

  late String _host;
  late int _panelPort;
  late String _adminUser;
  late String _mirrorMode;
  late String _domain;
  String _mirror = '';
  String _region = '';
  String _baseUrl = '';
  bool _reachable = false;
  String _message = '';
  String _fingerprint = '';
  String _status = 'running';
  final List<String> _logs = <String>[];
  late List<ProvisionStep> _steps;
  void Function(ProvisionJob)? _onUpdate;

  static List<ProvisionStep> _initialSteps() => const [
    ProvisionStep(key: 'connect', label: '连接服务器', status: 'pending'),
    ProvisionStep(key: 'check', label: '检查环境', status: 'pending'),
    ProvisionStep(key: 'upload', label: '下载脚本与程序', status: 'pending'),
    ProvisionStep(key: 'docker', label: '安装 Docker', status: 'pending'),
    ProvisionStep(key: 'init', label: '初始化配置与管理员', status: 'pending'),
    ProvisionStep(key: 'service', label: '安装并启动服务', status: 'pending'),
    ProvisionStep(key: 'verify', label: '验证面板', status: 'pending'),
  ];

  ProvisionJob _snapshot() => ProvisionJob(
    id: 'local-ssh',
    host: _host,
    panelPort: _panelPort,
    adminUser: _adminUser,
    status: _status,
    steps: List<ProvisionStep>.unmodifiable(_steps),
    log: _logs.join('\n'),
    reachable: _reachable,
    baseUrl: _baseUrl,
    message: _message,
    fingerprint: _fingerprint,
    mirrorMode: _mirrorMode,
    mirror: _mirror,
    region: _region,
  );

  void _emit() => _onUpdate?.call(_snapshot());

  void _setStep(String key, {String? status, String? detail}) {
    _steps = [
      for (final s in _steps)
        if (s.key == key)
          ProvisionStep(
            key: s.key,
            label: s.label,
            status: status ?? s.status,
            detail: detail ?? s.detail,
          )
        else
          s,
    ];
    _emit();
  }

  void _finishStep(String key, String detail) {
    _setStep(key, status: 'done', detail: detail);
  }

  void _appendLog(String line) {
    final clean = stripAnsi(line).trimRight();
    if (clean.isEmpty) return;
    _logs.add(clean);
    if (_logs.length > 500) {
      _logs.removeRange(0, _logs.length - 500);
    }
    _emit();
  }

  Future<void> start(
    SshProvisionRequest req, {
    required void Function(ProvisionJob job) onUpdate,
  }) async {
    _cancelled = false;
    _onUpdate = onUpdate;
    _host = req.host.trim();
    _panelPort = req.panelPort;
    _adminUser = req.adminUser.trim().isEmpty ? 'admin' : req.adminUser.trim();
    _mirrorMode = req.mirrorMode.trim().isEmpty
        ? 'auto'
        : req.mirrorMode.trim().toLowerCase();
    _domain = normalizeDomain(req.domain);
    _mirror = '';
    _region = '';
    _baseUrl = '';
    _reachable = false;
    _message = '';
    _fingerprint = '';
    _status = 'running';
    _logs.clear();
    _steps = _initialSteps();
    _emit();

    try {
      // ── 1. SSH 连接 ──────────────────────────────────────────────────
      _setStep('connect', status: 'running', detail: '正在通过 SSH 连接 $_host');
      final sshUser = req.sshUser.trim().isEmpty ? 'root' : req.sshUser.trim();
      final client = await _connect(
        host: _host,
        port: req.sshPort,
        user: sshUser,
        password: req.sshPassword,
      );
      _client = client;
      _ensureNotCancelled();
      _finishStep('connect', 'SSH 已连接');
      _appendLog('已通过 SSH 连接到 $_host:${req.sshPort}');

      // ── 2. 环境检查 ──────────────────────────────────────────────────
      _setStep('check', status: 'running', detail: '检查系统与端口');
      final arch = await _checkEnv(client, _panelPort);
      _ensureNotCancelled();
      if (_mirrorMode == 'auto') {
        _setStep('check', detail: '正在识别服务器地区（以选择 Docker 源）');
        _region = await _detectRegion(client);
      }
      _mirror = resolveMirror(_mirrorMode, _region);
      final checkDetail =
          '$arch · ${_mirror == 'cn' ? 'Docker 走国内镜像加速' : 'Docker 用官方源'}';
      _finishStep('check', checkDetail);
      _appendLog('环境检查通过：$checkDetail');

      // ── 3. 拉取并上传安装脚本 ────────────────────────────────────────
      _setStep('upload', status: 'running', detail: '正在获取最新安装脚本');
      final script = await _fetchInstallScript();
      _ensureNotCancelled();
      await _uploadScript(client, script);
      _ensureNotCancelled();
      _setStep('upload', status: 'running', detail: '安装脚本已就位，准备下载主程序');

      // ── 4. 执行安装脚本 ──────────────────────────────────────────────
      final args = <String>[
        'bash',
        '/tmp/hb-install/install.sh',
        '--port',
        '$_panelPort',
        '--username',
        _adminUser,
        '--mirror',
        _mirror,
        '--yes',
      ];
      final serviceName = req.serviceName.trim();
      if (serviceName.isNotEmpty && serviceName != 'hostbox') {
        args.addAll(['--service-name', serviceName]);
      }
      if (_domain.isNotEmpty) {
        args.addAll(['--domain', _domain]);
      }
      final email = req.email.trim();
      if (email.isNotEmpty) {
        args.addAll(['--email', email]);
      }
      final pwB64 = base64Encode(utf8.encode(req.adminPassword));
      final quotedArgs = args.map(shellQuote).join(' ');
      final cmd =
          'HOSTBOX_ADMIN_PASSWORD=\$(printf %s ${shellQuote(pwB64)} | base64 -d) $quotedArgs 2>&1';

      _appendLog('开始执行安装脚本');
      await _runInstallScript(client, cmd);
      _ensureNotCancelled();

      // ── 5. 手机直连验证面板 ──────────────────────────────────────────
      _setStep('verify', status: 'running', detail: '从手机端探测面板是否可达');
      await _verifyAndComplete(client);
    } catch (e) {
      if (_cancelled) return;
      final msg = _formatError(e);
      _status = 'failed';
      _message = msg;
      _steps = [
        for (final s in _steps)
          if (s.status == 'running')
            ProvisionStep(
              key: s.key,
              label: s.label,
              status: 'failed',
              detail: s.detail.isEmpty ? msg : s.detail,
            )
          else
            s,
      ];
      _appendLog('错误：$msg');
    } finally {
      _closeClient();
    }
  }

  void cancel() {
    _cancelled = true;
    try {
      _activeSession?.close();
    } catch (_) {}
    _activeSession = null;
    _closeClient();
  }

  Future<void> recheck() async {
    if (_host.isEmpty) return;
    _setStep('verify', status: 'running', detail: '重新探测面板');
    final probe = await _probeFromPhone(quick: true);
    _baseUrl = probe.baseUrl;
    _reachable = probe.reachable;
    _message = probe.note;
    if (probe.reachable) {
      _finishStep('verify', '面板已可访问');
    } else {
      _setStep(
        'verify',
        status: 'warn',
        detail: probe.note.isNotEmpty ? probe.note : '仍然访问不到面板端口',
      );
    }
  }

  void _ensureNotCancelled() {
    if (_cancelled) {
      throw StateError('已停止安装');
    }
  }

  void _closeClient() {
    try {
      _client?.close();
    } catch (_) {}
    _client = null;
  }

  Future<SSHClient> _connect({
    required String host,
    required int port,
    required String user,
    required String password,
  }) async {
    try {
      final socket = await SSHSocket.connect(
        host,
        port,
        timeout: const Duration(seconds: 15),
      );
      final client = SSHClient(
        socket,
        username: user,
        onPasswordRequest: () => password,
        onUserInfoRequest: (request) =>
            request.prompts.map((_) => password).toList(),
        onVerifyHostKey: (type, fingerprint) {
          final hex = fingerprint
              .map((b) => b.toRadixString(16).padLeft(2, '0'))
              .join(':');
          _fingerprint = '$type $hex';
          return true;
        },
      );
      await client.authenticated.timeout(const Duration(seconds: 15));
      return client;
    } on SSHAuthError {
      throw Exception('SSH 账号或密码不对，请检查 $user 密码');
    } on SocketException {
      throw Exception('连不上 $host:$port，请检查服务器 IP、SSH 端口和安全组');
    } on TimeoutException {
      throw Exception('连接 $host:$port 超时，请检查服务器网络和安全组');
    } catch (e) {
      throw Exception('SSH 连接失败：$e');
    }
  }

  Future<({String out, int exitCode})> _run(
    SSHClient client,
    String command,
  ) async {
    final res = await client.runWithResult(command);
    return (
      out: utf8.decode(res.output, allowMalformed: true),
      exitCode: res.exitCode ?? 0,
    );
  }

  Future<String> _checkEnv(SSHClient client, int panelPort) async {
    final uid = await _run(client, 'id -u');
    if (uid.exitCode != 0 || uid.out.trim() != '0') {
      throw Exception('SSH 账号不是 root，请使用 root 账号登录安装');
    }
    final sysd = await _run(client, 'command -v systemctl');
    if (sysd.exitCode != 0 || sysd.out.trim().isEmpty) {
      throw Exception('这台服务器没有 systemd，暂时不支持自动安装');
    }
    final uname = await _run(client, 'uname -m');
    final arch = uname.out.trim();
    if (arch != 'x86_64' && arch != 'aarch64' && arch != 'arm64') {
      throw Exception('暂不支持当前服务器架构：$arch');
    }
    final installed = await _run(client, 'test -x /usr/local/bin/hostbox');
    if (installed.exitCode != 0) {
      final portCheck = await _run(
        client,
        "ss -tlnH 'sport = :$panelPort' 2>/dev/null | head -1",
      );
      if (portCheck.out.trim().isNotEmpty) {
        throw Exception('面板端口 $panelPort 已被其它程序占用，请换一个端口');
      }
      if (_domain.isNotEmpty) {
        for (final p in const [80, 443]) {
          final webPortCheck = await _run(
            client,
            "ss -tlnH 'sport = :$p' 2>/dev/null | head -1",
          );
          if (webPortCheck.out.trim().isNotEmpty) {
            throw Exception('端口 $p 已被其它程序占用，请先释放后再配域名');
          }
        }
      }
    }
    return arch == 'x86_64' ? 'amd64' : 'arm64';
  }

  Future<String> _detectRegion(SSHClient client) async {
    try {
      final trace = await _run(
        client,
        "curl -fsS -m 6 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null | sed -n 's/^loc=//p' | head -n1",
      );
      final loc = trace.out.trim();
      if (trace.exitCode == 0 && loc.isNotEmpty) return loc;
      final dockerProbe = await _run(
        client,
        'curl -fsS -m 5 -o /dev/null https://download.docker.com/ 2>/dev/null',
      );
      if (dockerProbe.exitCode == 0) return 'GLOBAL';
    } catch (_) {}
    return '';
  }

  Future<String> _fetchInstallScript() async {
    try {
      final res = await _dio.get<String>(
        defaultInstallScriptUrl,
        options: Options(responseType: ResponseType.plain),
      );
      final body = res.data ?? '';
      if (!body.trimLeft().startsWith('#!')) {
        throw Exception('安装脚本内容格式异常（返回不是脚本）');
      }
      return body;
    } on DioException catch (e) {
      throw Exception('下载安装脚本失败：${e.message ?? e}');
    }
  }

  Future<void> _uploadScript(SSHClient client, String script) async {
    final session = await client.execute(
      'mkdir -p /tmp/hb-install && cat > /tmp/hb-install/install.sh && chmod 755 /tmp/hb-install/install.sh',
    );
    _activeSession = session;
    try {
      session.stdin.add(Uint8List.fromList(utf8.encode(script)));
      await session.stdin.close();
      await session.done;
      if (session.exitCode != null && session.exitCode != 0) {
        throw Exception('写入安装脚本到服务器失败（退出码 ${session.exitCode}）');
      }
    } finally {
      _activeSession = null;
    }
  }

  Future<void> _runInstallScript(SSHClient client, String cmd) async {
    final session = await client.execute(cmd);
    _activeSession = session;
    var dockerStarted = false;
    var uploadFinished = false;
    var dockerFinished = false;

    void markUploadDone() {
      if (!uploadFinished) {
        uploadFinished = true;
        _finishStep('upload', '脚本与主程序已就位');
      }
    }

    void markDockerDone(String detail) {
      if (!dockerFinished) {
        dockerFinished = true;
        _finishStep('docker', detail);
      }
    }

    void handleLine(String raw) {
      final line = stripAnsi(raw).trimRight();
      if (line.isEmpty) return;
      _appendLog(line);

      if (line.contains('下载 hostbox')) {
        _setStep('upload', status: 'running', detail: '正在下载 Hostbox 主程序');
      } else if (line.contains('安装 Docker（')) {
        markUploadDone();
        if (!dockerStarted) {
          dockerStarted = true;
          _setStep('docker', status: 'running', detail: '正在安装 Docker');
        }
      } else if (line.contains('Docker 已就绪，跳过安装')) {
        markUploadDone();
        markDockerDone('已安装 Docker，跳过');
      } else if (line.contains('写入程序文件')) {
        markUploadDone();
        if (!dockerFinished) {
          markDockerDone(dockerStarted ? 'Docker 已安装' : 'Docker 已就绪');
        }
      } else if (line.contains('初始化配置')) {
        markUploadDone();
        if (!dockerFinished) {
          markDockerDone(dockerStarted ? 'Docker 已安装' : 'Docker 已就绪');
        }
        _setStep('init', status: 'running', detail: '写入配置并创建管理员');
      } else if (line.contains('安装 systemd 服务')) {
        _finishStep('init', '配置与管理员已就绪');
        _setStep('service', status: 'running', detail: '写入服务并启动');
      } else if (line.contains('等待服务启动')) {
        _finishStep('service', '服务已启动');
      }
    }

    final stdoutDone = Completer<void>();
    final stderrDone = Completer<void>();
    final outSub = session.stdout
        .cast<List<int>>()
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(
          handleLine,
          onDone: () {
            if (!stdoutDone.isCompleted) stdoutDone.complete();
          },
          onError: (_) {
            if (!stdoutDone.isCompleted) stdoutDone.complete();
          },
        );
    final errSub = session.stderr
        .cast<List<int>>()
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(
          handleLine,
          onDone: () {
            if (!stderrDone.isCompleted) stderrDone.complete();
          },
          onError: (_) {
            if (!stderrDone.isCompleted) stderrDone.complete();
          },
        );

    try {
      await session.done;
      await Future.wait([stdoutDone.future, stderrDone.future]);
    } finally {
      await outSub.cancel();
      await errSub.cancel();
      _activeSession = null;
    }

    if (_cancelled) return;
    final code = session.exitCode;
    if (code != null && code != 0) {
      throw Exception(extractLastError(_logs));
    }
    markUploadDone();
    if (!dockerFinished) {
      markDockerDone(dockerStarted ? 'Docker 已安装' : 'Docker 已就绪');
    }
    _finishStep('init', '配置与管理员已就绪');
    _finishStep('service', '服务已启动');
  }

  Future<void> _verifyAndComplete(SSHClient client) async {
    final probe = await _probeFromPhone(quick: false);
    if (_cancelled) return;

    _baseUrl = probe.baseUrl;
    _reachable = probe.reachable;

    if (probe.reachable) {
      _status = 'done';
      _message = probe.note;
      _finishStep('verify', '面板已可访问');
      _appendLog('安装完成：$_baseUrl');
      return;
    }

    final local = await _run(
      client,
      'curl -fsS -m 3 http://127.0.0.1:$_panelPort/api/v1/healthz',
    );
    if (local.exitCode == 0 && local.out.contains('ok')) {
      _status = 'done';
      _reachable = false;
      _message = probe.note.isNotEmpty
          ? '${probe.note}（服务本身已在本机正常启动）'
          : '服务已装好，但手机访问不到 $_host:$_panelPort，请检查云厂商安全组或防火墙（服务本身已在本机正常启动）';
      _setStep('verify', status: 'warn', detail: _message);
      _appendLog('安装完成（本机健康检查正常，外网暂不可达）');
      return;
    }

    throw Exception('面板没有起来，请登录服务器执行 journalctl -u hostbox 查看日志');
  }

  Future<bool> _hitHealth(String base) async {
    try {
      final res = await _dio.get<dynamic>(
        '$base/api/v1/healthz',
        options: Options(
          sendTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<({String baseUrl, bool reachable, String note})> _probeFromPhone({
    required bool quick,
  }) async {
    final ipBase = 'http://$_host:$_panelPort';
    if (_domain.isNotEmpty) {
      final domainBase = 'https://$_domain';
      final domainTries = quick ? 2 : 20;
      for (var i = 0; i < domainTries; i++) {
        if (_cancelled) return (baseUrl: domainBase, reachable: false, note: '');
        if (await _hitHealth(domainBase)) {
          return (baseUrl: domainBase, reachable: true, note: '');
        }
        if (i + 1 < domainTries) {
          await Future<void>.delayed(const Duration(seconds: 2));
        }
      }
      final ipTries = quick ? 2 : 8;
      for (var i = 0; i < ipTries; i++) {
        if (_cancelled) return (baseUrl: ipBase, reachable: false, note: '');
        if (await _hitHealth(ipBase)) {
          return (
            baseUrl: ipBase,
            reachable: true,
            note: '域名证书还在签发，先用 IP 访问；过几分钟换成 $domainBase',
          );
        }
        if (i + 1 < ipTries) {
          await Future<void>.delayed(const Duration(seconds: 2));
        }
      }
      return (
        baseUrl: ipBase,
        reachable: false,
        note: '服务已装好，但 $_domain 和 $ipBase 都还没通，请检查域名解析、80/443 端口和安全组',
      );
    }

    final ipTries = quick ? 2 : 15;
    for (var i = 0; i < ipTries; i++) {
      if (_cancelled) return (baseUrl: ipBase, reachable: false, note: '');
      if (await _hitHealth(ipBase)) {
        return (baseUrl: ipBase, reachable: true, note: '');
      }
      if (i + 1 < ipTries) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    return (
      baseUrl: ipBase,
      reachable: false,
      note: '服务已装好，但从手机这边访问不到 $_host:$_panelPort，多半是云厂商安全组或防火墙没放通这个端口',
    );
  }
}
