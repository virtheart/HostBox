import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../services/deployment_service.dart';
import '../../services/project_service.dart';
import '../../services/server_service.dart';
import '../../models/deployment_model.dart';
import '../../models/project_model.dart';
import '../../models/server_model.dart';

/// 首页 - 仪表盘
/// 
/// API 接口映射：
/// - 用户信息：user.get
/// - 服务器指标：user.getServerMetrics / server.getServerMetrics
/// - 项目列表：project.all
/// - 容器信息：docker.getContainers
/// - 部署历史：deployment.all
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final DeploymentService _deploymentService = DeploymentService();
  final ProjectService _projectService = ProjectService();
  final ServerService _serverService = ServerService();
  
  List<DeploymentModel> _recentDeployments = [];
  List<ProjectModel> _projects = [];
  ServerStatsModel? _serverStats;
  int _containerCount = 0;
  int _certificateCount = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// 加载数据
  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 并行加载所有数据（使用 eagerError: false 避免单个接口失败导致全部失败）
      final results = await Future.wait([
        _projectService.getAllProjects(),
        _deploymentService.getRecentDeployments(limit: 3),
        _serverService.getServerStats(),
        _serverService.getDockerContainers(),
        _serverService.getAllCertificates(),
      ], eagerError: false);
      
      setState(() {
        _projects = results[0] as List<ProjectModel>;
        _recentDeployments = results[1] as List<DeploymentModel>;
        _serverStats = results[2] as ServerStatsModel?;
        _containerCount = (results[3] as List<DockerContainerModel>).length;
        
        // 安全获取证书数量
        try {
          _certificateCount = (results[4] as List).length;
          debugPrint('证书数量: $_certificateCount');
        } catch (e) {
          debugPrint('获取证书数量失败: $e');
          _certificateCount = 0;
        }
      });
    } catch (e) {
      debugPrint('加载数据失败: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                // 页面标题和用户信息
                _buildHeader(),
                const SizedBox(height: 20),
                
                // 服务器状态和统计卡片 - API: server.all, user.getServerMetrics, project.all, docker.getContainers
                _buildServerStatusCard(),
                const SizedBox(height: 16),
                
                // 快速操作
                _buildQuickActions(),
                const SizedBox(height: 16),
                
                // 最近部署 - API: deployment.all
                _buildRecentDeployments(),
                const SizedBox(height: 16),
                
                // 活跃项目 - API: project.all
                _buildActiveProjects(),
                const SizedBox(height: 100), // 底部导航栏空间
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 顶部标题和用户信息
  /// API: user.get
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dokploy',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              '欢迎回来 👋',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        // 用户头像 - 点击查看用户信息
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person,
            color: AppColors.primary,
            size: 20,
          ),
        ),
      ],
    );
  }

  /// 服务器状态卡片（整合快速统计）
  /// API: user.getServerMetrics, server.getServerMetrics, project.all, docker.getContainers
  Widget _buildServerStatusCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.9),
            AppColors.geekblue.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题和状态
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.cloud_done, color: Colors.white, size: 22),
                  SizedBox(width: 8),
                  Text(
                    '服务器概览',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.green.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.circle, color: AppColors.green, size: 7),
                    SizedBox(width: 5),
                    Text(
                      '运行中',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // 服务器指标
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  'CPU',
                  _serverStats?.cpuUsage != null 
                    ? '${_serverStats!.cpuUsage!.toStringAsFixed(1)}%' 
                    : '--',
                  Icons.memory,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricItem(
                  '内存',
                  _serverStats?.memoryUsage != null 
                    ? '${_serverStats!.memoryUsage!.toStringAsFixed(1)}%' 
                    : '--',
                  Icons.storage,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricItem(
                  '磁盘',
                  _serverStats?.diskUsage != null 
                    ? '${_serverStats!.diskUsage!.toStringAsFixed(1)}%' 
                    : '--',
                  Icons.sd_storage,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // 分割线
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.15),
          ),
          
          const SizedBox(height: 12),
          
          // 快速统计
          Column(
            children: [
              // 第一排：项目、应用、容器
              Row(
                children: [
                  Expanded(
                    child: _buildCompactStatItem(
                      '项目',
                      '${_projects.length}',
                      Icons.folder_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildCompactStatItem(
                      '应用',
                      '${_getApplicationCount()}',
                      Icons.apps_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildCompactStatItem(
                      '容器',
                      '$_containerCount',
                      Icons.widgets_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 第二排：证书
              Row(
                children: [
                  Expanded(
                    child: _buildCompactStatItem(
                      '证书',
                      '$_certificateCount',
                      Icons.security_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(child: SizedBox()),
                  const SizedBox(width: 10),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  /// 紧凑型统计项（用于服务器卡片内）
  Widget _buildCompactStatItem(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  /// 快速操作
  /// API: application.create, project.create 等
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '快速操作',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                '创建项目',
                Icons.create_new_folder,
                AppColors.primary,
                () {
                  // TODO: 调用 project.create
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                '部署应用',
                Icons.rocket_launch,
                AppColors.green,
                () {
                  // TODO: 调用 application.create
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                '添加数据库',
                Icons.storage_rounded,
                AppColors.purple,
                () {
                  // TODO: 显示数据库类型选择
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// 最近部署
  /// API: deployment.all
  Widget _buildRecentDeployments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '最近部署',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () {
                // TODO: 查看全部部署
              },
              child: const Text(
                '查看全部',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            : _recentDeployments.isEmpty
                ? _buildEmptyState()
                : Column(
                    children: _recentDeployments.map((deployment) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildDeploymentItem(deployment),
                      );
                    }).toList(),
                  ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: Column(
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 48,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 12),
            Text(
              '暂无部署记录',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeploymentItem(DeploymentModel deployment) {
    // 根据状态确定颜色和图标
    Color color;
    IconData icon;
    
    switch (deployment.status?.toLowerCase()) {
      case 'success':
        color = AppColors.green;
        icon = Icons.check_circle;
        break;
      case 'running':
        color = AppColors.orange;
        icon = Icons.sync;
        break;
      case 'error':
        color = AppColors.red;
        icon = Icons.error;
        break;
      case 'cancelled':
        color = AppColors.textSecondary;
        icon = Icons.cancel;
        break;
      default:
        color = AppColors.textSecondary;
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deployment.title ?? 'Unknown',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  deployment.statusText,
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Text(
            deployment.relativeTime,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  /// 统计所有应用数量
  int _getApplicationCount() {
    int count = 0;
    for (var project in _projects) {
      if (project.environments != null) {
        for (var env in project.environments!) {
          count += env.applications?.length ?? 0;
        }
      }
    }
    return count;
  }

  /// 活跃项目（宫格布局）
  /// API: project.all
  Widget _buildActiveProjects() {
    // 项目颜色列表
    final projectColors = [
      AppColors.primary,
      AppColors.purple,
      AppColors.cyan,
      AppColors.green,
      AppColors.orange,
      AppColors.geekblue,
      AppColors.magenta,
      AppColors.volcano,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '活跃项目',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () {
                // TODO: 查看所有项目
              },
              child: const Text(
                '查看全部',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // 显示真实的项目数据
        if (_projects.isEmpty && !_isLoading)
          Container(
            padding: const EdgeInsets.all(20),
            alignment: Alignment.center,
            child: const Text(
              '暂无项目',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          )
        else
          // 宫格布局，最多显示 8 个项目
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, // 一排四个
              childAspectRatio: 0.9, // 宽高比调整为接近正方形
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _projects.length > 8 ? 8 : _projects.length,
            itemBuilder: (context, index) {
              final project = _projects[index];
              final color = projectColors[index % projectColors.length];
              
              // 统计项目下的应用数量
              int appCount = 0;
              if (project.environments != null) {
                for (var env in project.environments!) {
                  appCount += env.applications?.length ?? 0;
                }
              }
              
              return _buildProjectGridItem(project, appCount, color);
            },
          ),
      ],
    );
  }

  /// 宫格项目卡片（紧凑型，一排四个）
  Widget _buildProjectGridItem(ProjectModel project, int appCount, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // TODO: 跳转到项目详情
          },
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 顶部：图标和状态
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            color.withValues(alpha: 0.8),
                            color.withValues(alpha: 0.6),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.folder_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                // 底部：项目信息
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          Icons.apps,
                          size: 11,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '$appCount 应用',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
