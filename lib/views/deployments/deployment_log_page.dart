import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../config/app_colors.dart';
import '../../models/deployment_model.dart';
import '../../widgets/common/breathing_dot.dart';

/// 部署日志查看页面（全屏展示）
class DeploymentLogPage extends StatefulWidget {
  const DeploymentLogPage({super.key});

  @override
  State<DeploymentLogPage> createState() => _DeploymentLogPageState();
}

class _DeploymentLogPageState extends State<DeploymentLogPage> {
  late DeploymentModel deployment;
  WebSocketChannel? _channel;
  final List<String> _logLines = [];
  final ScrollController _scrollController = ScrollController();
  bool _isConnected = false;
  bool _hasError = false;
  String? _errorMessage;
  bool _autoScroll = true;
  StreamSubscription? _logSubscription;

  @override
  void initState() {
    super.initState();
    deployment = Get.arguments as DeploymentModel;
    _connectToWebSocket();
  }

  @override
  void dispose() {
    _logSubscription?.cancel();
    _channel?.sink.close();
    _scrollController.dispose();
    super.dispose();
  }

  /// 连接到 WebSocket
  void _connectToWebSocket() {
    if (deployment.logPath == null) {
      setState(() {
        _hasError = true;
        _errorMessage = '日志路径不存在';
      });
      return;
    }

    try {
      // 构建 WebSocket URL
      final wsUrl = Uri.parse(
        'wss://panel.virtheart.com/listen-deployment?logPath=${Uri.encodeComponent(deployment.logPath!)}',
      );

      _channel = WebSocketChannel.connect(wsUrl);

      setState(() {
        _isConnected = true;
        _hasError = false;
      });

      // 监听日志流
      _logSubscription = _channel!.stream.listen(
        (data) {
          setState(() {
            final logLine = data.toString();
            if (logLine.isNotEmpty) {
              _logLines.add(logLine);
              
              // 自动滚动到底部
              if (_autoScroll && _scrollController.hasClients) {
                Future.delayed(const Duration(milliseconds: 100), () {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                    );
                  }
                });
              }
            }
          });
        },
        onError: (error) {
          setState(() {
            _hasError = true;
            _errorMessage = error.toString();
            _isConnected = false;
          });
        },
        onDone: () {
          setState(() {
            _isConnected = false;
          });
        },
      );
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _isConnected = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      body: SafeArea(
        child: Column(
          children: [
            // 顶部导航栏
            _buildHeader(),
            // 日志内容区域
            Expanded(
              child: _buildLogContent(),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建顶部导航栏
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2D2D),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 第一行：返回按钮、标题、状态指示器
          Row(
            children: [
              // 返回按钮
              GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              
              // 标题
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deployment.title ?? 'Unknown',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      '部署日志',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              
              // 连接状态指示器
              if (_isConnected)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.green,
                        AppColors.green.withValues(alpha: 0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.green.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BreathingDot(
                        color: Colors.white,
                        size: 6,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '实时',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              
              // 自动滚动开关
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _autoScroll = !_autoScroll;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _autoScroll
                        ? AppColors.primary.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _autoScroll
                          ? AppColors.primary
                          : Colors.white.withValues(alpha: 0.1),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    _autoScroll ? Icons.arrow_downward : Icons.arrow_downward_outlined,
                    size: 18,
                    color: _autoScroll ? AppColors.primary : Colors.white70,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // 第二行：日志路径
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.folder_outlined,
                  size: 14,
                  color: Colors.white70,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    deployment.logPath ?? 'N/A',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                      fontFamily: 'monospace',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建日志内容
  Widget _buildLogContent() {
    // 错误状态
    if (_hasError) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.red.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.red.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.error_outline,
                  color: AppColors.red,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '连接失败',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage ?? '未知错误',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _hasError = false;
                    _errorMessage = null;
                    _logLines.clear();
                  });
                  _connectToWebSocket();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('重试'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 加载状态
    if (_logLines.isEmpty && _isConnected) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
            const SizedBox(height: 20),
            const Text(
              '正在加载日志...',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      );
    }

    // 显示日志
    if (_logLines.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: ListView.builder(
          controller: _scrollController,
          itemCount: _logLines.length,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 行号
                  Container(
                    width: 50,
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.3),
                        fontFamily: 'monospace',
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  // 日志内容
                  Expanded(
                    child: SelectableText(
                      _logLines[index],
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFD4D4D4),
                        fontFamily: 'monospace',
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    // 空状态
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.article_outlined,
            size: 64,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Text(
            '暂无日志',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

