import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'models.dart';
import 'providers.dart';
import 'server_store.dart';

/// 面板推来的实时事件。
sealed class RealtimeEvent {
  const RealtimeEvent();
}

class OverviewEvent extends RealtimeEvent {
  const OverviewEvent(this.data);
  final Overview data;
}

class ProjectsEvent extends RealtimeEvent {
  const ProjectsEvent(this.items);
  final List<ProjectSummary> items;
}

class NotificationEvent extends RealtimeEvent {
  const NotificationEvent(this.notification);
  final NotificationInfo notification;
}

/// 每台服务器一条 WebSocket，断线后按 1s、2s、4s… 退避重连，最多 30s 一次。
class RealtimeClient {
  RealtimeClient(this.server) {
    _connect();
  }

  final ServerConfig server;
  final _events = StreamController<RealtimeEvent>.broadcast();
  WebSocketChannel? _channel;
  Timer? _retry;
  int _attempt = 0;
  bool _closed = false;

  Stream<RealtimeEvent> get events => _events.stream;

  Uri get _uri {
    final base = Uri.parse(server.address);
    final wsScheme = base.scheme == 'http' ? 'ws' : 'wss';
    return base.replace(
      scheme: wsScheme,
      path: '${base.path.replaceAll(RegExp(r'/+$'), '')}/api/v1/ws',
      queryParameters: {'token': server.token},
    );
  }

  void _connect() {
    if (_closed) return;
    try {
      final channel = WebSocketChannel.connect(_uri);
      _channel = channel;
      channel.stream.listen(
        (raw) {
          _attempt = 0;
          _handle(raw);
        },
        onError: (Object _) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _handle(Object raw) {
    if (raw is! String) return;
    try {
      final msg = jsonDecode(raw);
      if (msg is! Map<String, dynamic>) return;
      final data = msg['data'];
      switch (msg['type']) {
        case 'overview':
          if (data is Map<String, dynamic>) {
            _events.add(OverviewEvent(Overview.fromJson(data)));
          }
        case 'projects':
          if (data is Map<String, dynamic>) {
            final items = (data['items'] as List? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map(ProjectSummary.fromJson)
                .toList();
            _events.add(ProjectsEvent(items));
          }
        case 'notification':
          if (data is Map<String, dynamic>) {
            _events.add(NotificationEvent(NotificationInfo.fromJson(data)));
          }
      }
    } catch (_) {
      // 一条消息解析失败不影响后续事件。
    }
  }

  void _scheduleReconnect() {
    if (_closed) return;
    _channel = null;
    if (_retry != null) return;
    final delay = Duration(seconds: 1 << _attempt.clamp(0, 5));
    _attempt++;
    _retry = Timer(delay, () {
      _retry = null;
      _connect();
    });
  }

  void close() {
    _closed = true;
    _retry?.cancel();
    _retry = null;
    _channel?.sink.close();
    _events.close();
  }
}

/// 实时事件流：切换服务器会自动重建连接。
final realtimeProvider = StreamProvider<RealtimeEvent>((ref) {
  final server = ref.watch(activeServerProvider);
  if (server == null) return const Stream<RealtimeEvent>.empty();
  final client = RealtimeClient(server);
  ref.onDispose(client.close);
  return client.events;
});
