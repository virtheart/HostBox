import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
import '../../widgets/home/home_header.dart';
import '../../widgets/home/quick_entry_card.dart';
import '../../widgets/home/deployment_list.dart';
import '../../widgets/home/project_grid.dart';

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

  @override
  void initState() {
    super.initState();
    
    // 初始化页面进入动画
    _pageAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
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
                _buildAnimatedWidget(const HomeHeader(), 0),
                const SizedBox(height: 20),
                
                // 快速入口卡片 - API: project.all, docker.getContainers, certificates.all
                _buildAnimatedWidget(
                  QuickEntryCard(
                    projects: _projects,
                    containerCount: _containerCount,
                    certificateCount: _certificateCount,
                    onNewApp: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('feature_in_development'.tr)),
                      );
                    },
                    onNewProject: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('feature_in_development'.tr)),
                      );
                    },
                    onViewContainers: () {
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
                  0.15,
                ),
                const SizedBox(height: 16),
                
                // 最近部署 - API: deployment.all
                _buildAnimatedWidget(
                  DeploymentList(
                    deployments: _recentDeployments,
                    isLoading: _isLoading,
                    onViewAll: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const DeploymentsPage(
                            gradientColor: AppColors.primary,
                          ),
                        ),
                      );
                    },
                  ),
                  0.3,
                ),
                const SizedBox(height: 16),
                
                // 活跃项目 - API: project.all
                _buildAnimatedWidget(
                  ProjectGrid(
                    projects: _projects,
                    isLoading: _isLoading,
                    onViewAll: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProjectsPage(
                            gradientColor: AppColors.primary,
                          ),
                        ),
                      );
                    },
                  ),
                  0.45,
                ),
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
}
