import 'dart:async';
import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../services/deployment_service.dart';
import '../../services/project_service.dart';
import '../../services/server_service.dart';
import '../../models/deployment_model.dart';
import '../../models/project_model.dart';
import '../../models/server_model.dart';
import '../deployments/deployments_page.dart';
import '../projects/projects_page.dart';
import '../containers/containers_page.dart';

/// 首页 - 仪表盘
/// 
/// API 接口映射：
/// - 项目列表：project.all
/// - 容器信息：docker.getContainers
/// - 证书列表：certificates.all
/// - 部署历史：deployment.all
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final DeploymentService _deploymentService = DeploymentService();
  final ProjectService _projectService = ProjectService();
  final ServerService _serverService = ServerService();
  
  List<DeploymentModel> _recentDeployments = [];
  List<ProjectModel> _projects = [];
  int _containerCount = 0;
  int _certificateCount = 0;
  bool _isLoading = false;

  // 定时器
  Timer? _statsTimer;          // 统计数据定时器 (2分钟)
  Timer? _deploymentsTimer;    // 部署数据定时器 (1分钟)
  Timer? _projectsTimer;       // 项目数据定时器 (1分钟)

  // 动画控制器
  late AnimationController _pageAnimationController;
  late AnimationController _breathingController;

  @override
  void initState() {
    super.initState();
    
    // 初始化页面进入动画
    _pageAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
    // 初始化呼吸灯动画（单向循环）
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();
    
    // 初始加载所有数据
    _loadAllData();
    
    // 设置定时器
    _setupTimers();
    
    // 启动页面动画
    _pageAnimationController.forward();
  }

  @override
  void dispose() {
    // 清理定时器
    _statsTimer?.cancel();
    _deploymentsTimer?.cancel();
    _projectsTimer?.cancel();
    
    // 清理动画控制器
    _pageAnimationController.dispose();
    _breathingController.dispose();
    
    super.dispose();
  }

  /// 设置定时器
  void _setupTimers() {
    // 统计数据（容器、证书数量）- 每2分钟更新一次
    _statsTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => _loadStatsData(),
    );

    // 最新部署 - 每1分钟更新一次
    _deploymentsTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _loadDeploymentsData(),
    );

    // 活跃项目 - 每1分钟更新一次
    _projectsTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _loadProjectsData(),
    );
  }

  /// 初始加载所有数据
  Future<void> _loadAllData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 并行加载所有数据
      await Future.wait([
        _loadStatsData(),
        _loadDeploymentsData(),
        _loadProjectsData(),
      ], eagerError: false);
    } catch (e) {
      debugPrint('加载数据失败: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// 手动刷新所有数据（用于下拉刷新）
  Future<void> _loadData() async {
    // 并行刷新所有数据
    await Future.wait([
      _loadStatsData(),
      _loadDeploymentsData(),
      _loadProjectsData(),
    ], eagerError: false);
  }

  /// 加载统计数据（容器、证书数量）
  Future<void> _loadStatsData() async {
    try {
      final results = await Future.wait([
        _serverService.getDockerContainers(),
        _serverService.getAllCertificates(),
      ], eagerError: false);
      
      if (mounted) {
        setState(() {
          _containerCount = (results[0] as List<DockerContainerModel>).length;
          try {
            _certificateCount = (results[1] as List).length;
          } catch (e) {
            debugPrint('获取证书数量失败: $e');
            _certificateCount = 0;
          }
        });
      }
    } catch (e) {
      debugPrint('加载统计数据失败: $e');
    }
  }

  /// 加载部署数据
  Future<void> _loadDeploymentsData() async {
    try {
      final deployments = await _deploymentService.getRecentDeployments(limit: 3);
      if (mounted) {
        setState(() {
          _recentDeployments = deployments;
        });
      }
    } catch (e) {
      debugPrint('加载部署数据失败: $e');
    }
  }

  /// 加载项目数据
  Future<void> _loadProjectsData() async {
    try {
      final projects = await _projectService.getAllProjects();
      if (mounted) {
        setState(() {
          _projects = projects;
        });
      }
    } catch (e) {
      debugPrint('加载项目数据失败: $e');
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
                _buildAnimatedWidget(_buildHeader(), 0),
                const SizedBox(height: 20),
                
                // 快速入口卡片 - API: project.all, docker.getContainers, certificates.all
                _buildAnimatedWidget(_buildServerStatusCard(), 0.15),
                const SizedBox(height: 16),
                
                // 最近部署 - API: deployment.all
                _buildAnimatedWidget(_buildRecentDeployments(), 0.3),
                const SizedBox(height: 16),
                
                // 活跃项目 - API: project.all
                _buildAnimatedWidget(_buildActiveProjects(), 0.45),
                const SizedBox(height: 100), // 底部导航栏空间
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 动画包装器
  Widget _buildAnimatedWidget(Widget child, double delay) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: _pageAnimationController,
        curve: Interval(delay, delay + 0.4, curve: Curves.easeOut),
      ),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _pageAnimationController,
          curve: Interval(delay, delay + 0.4, curve: Curves.easeOut),
        )),
        child: child,
      ),
    );
  }

  /// 呼吸灯效果 - 连续波纹从内向外扩散（无缝循环）
  Widget _buildBreathingDot({
    required Color color,
    double size = 6,
  }) {
    return AnimatedBuilder(
      animation: _breathingController,
      builder: (context, child) {
        // 动画值：0 -> 1（单向循环）
        final value = _breathingController.value;
        
        // 创建多个连续的波纹，确保无缝循环
        // 每个波纹扩散时间为半个周期，每隔1/3周期发射一个
        final waves = <Widget>[];
        
        for (int i = 0; i < 3; i++) {
          // 每个波纹的启动偏移量（每隔1/3发射一个）
          final offset = i * 0.33;
          // 计算当前波纹的进度（使用模运算处理循环）
          final adjustedValue = (value + offset) % 1.0;
          // 每个波纹扩散时间为半个周期，所以乘以2
          final progress = adjustedValue * 2;
          
          // 只显示进度在0-1之间的波纹（正在扩散的波纹）
          if (progress <= 1.0) {
            waves.add(
              _buildWaveCircle(
                size: size,
                progress: progress,
                color: color,
              ),
            );
          }
        }
        
        return SizedBox(
          width: size * 2.5,
          height: size * 2.5,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ...waves,
              // 中心实心圆点
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.5),
                      blurRadius: 2,
                      spreadRadius: 0.5,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 单个波纹圆圈
  Widget _buildWaveCircle({
    required double size,
    required double progress,
    required Color color,
  }) {
    // 从中心(1.0)扩散到外围(2.5)
    final scale = 1.0 + (1.5 * progress);
    // 透明度从0.6逐渐降到0
    final opacity = 0.6 * (1 - progress);
    
    return Transform.scale(
      scale: scale,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: opacity),
            width: 1.5,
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

  /// 快速入口卡片（整合快速统计和快捷操作）
  /// API: project.all, docker.getContainers, certificates.all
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
                  Icon(Icons.dashboard_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 8),
                  Text(
                    '快速入口',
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
                child: Row(
                  children: [
                    _buildBreathingDot(
                      color: AppColors.green,
                      size: 5,
                    ),
                    const SizedBox(width: 5),
                    const Text(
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
          const SizedBox(height: 16),
          
          // 快捷操作
          Row(
            children: [
              Expanded(
                child: _buildQuickActionButton(
                  '新建应用',
                  Icons.add_circle_outline,
                  () {
                    // TODO: 导航到新建应用页面
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('功能开发中...')),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildQuickActionButton(
                  '新建项目',
                  Icons.folder_outlined,
                  () {
                    // TODO: 导航到新建项目页面
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('功能开发中...')),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildQuickActionButton(
                  '查看容器',
                  Icons.view_in_ar_outlined,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ContainersPage(
                          gradientColor: AppColors.cyan,
                        ),
                      ),
                    );
                  },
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
          
          // 快速统计（一排四个）
          Row(
            children: [
              Expanded(
                child: _buildCompactStatItem(
                  '项目',
                  '${_projects.length}',
                  Icons.folder_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCompactStatItem(
                  '应用',
                  '${_getApplicationCount()}',
                  Icons.apps_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCompactStatItem(
                  '容器',
                  '$_containerCount',
                  Icons.widgets_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCompactStatItem(
                  '证书',
                  '$_certificateCount',
                  Icons.security_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton(String label, IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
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
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DeploymentsPage(
                      gradientColor: AppColors.primary,
                    ),
                  ),
                );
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
                Row(
                  children: [
                    // 状态呼吸灯 - 只在running或done状态显示
                    if (deployment.status?.toLowerCase() == 'running' ||
                        deployment.status?.toLowerCase() == 'done')
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _buildBreathingDot(
                          color: color,
                          size: 6,
                        ),
                      ),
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
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProjectsPage(
                      gradientColor: AppColors.primary,
                    ),
                  ),
                );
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
          // 宫格布局，最多显示 9 个项目
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, // 一排三个
              childAspectRatio: 0.95, // 宽高比
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: _projects.length > 9 ? 9 : _projects.length,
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

  /// 宫格项目卡片（一排三个）
  Widget _buildProjectGridItem(ProjectModel project, int appCount, Color color) {
    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // TODO: 跳转到项目详情
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 顶部：图标和状态
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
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
                        size: 18,
                      ),
                    ),
                    // 活跃状态呼吸灯
                    _buildBreathingDot(
                      color: AppColors.green,
                      size: 6,
                    ),
                  ],
                ),
                
                const SizedBox(height: 10),
                
                // 底部：项目信息
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.apps,
                          size: 12,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '$appCount 个应用',
                            style: const TextStyle(
                              fontSize: 11,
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
