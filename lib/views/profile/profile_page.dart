import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../widgets/profile/profile_header.dart';
import '../../widgets/profile/user_card.dart';
import '../../widgets/profile/settings_grid_item.dart';
import '../../widgets/profile/server_metrics_card.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';
import '../../models/server_model.dart';
import 'user_detail_page.dart';

/// 个人中心页面
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  final UserService _userService = UserService();
  UserModel? _userModel;
  ServerStatsModel? _serverMetrics;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _animationController.forward();
    _loadUserData();
  }

  /// 加载用户数据和服务器指标
  Future<void> _loadUserData() async {
    try {
      // 并行获取用户数据和服务器指标
      final results = await Future.wait([
        _userService.getCurrentUser(),
        _userService.getServerMetrics(),
      ]);
      
      if (mounted) {
        setState(() {
          _userModel = results[0] as UserModel?;
          _serverMetrics = results[1] as ServerStatsModel?;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      print('加载数据失败: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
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
              AppColors.orange.withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadUserData,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      // 页面标题
                      _buildAnimated(const ProfileHeader(), 0),
                      const SizedBox(height: 24),
                      // 用户信息卡片
                      _buildAnimated(
                        UserCard(
                          name: _userModel?.user?.name ?? '用户',
                          email: _userModel?.user?.email ?? '',
                          onTap: () {
                            if (_userModel != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => UserDetailPage(
                                    userModel: _userModel!,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        0.2,
                      ),
                      const SizedBox(height: 20),
                      // 服务器指标卡片
                      _buildAnimated(
                        ServerMetricsCard(
                          metrics: _serverMetrics,
                          serverIp: _userModel?.user?.serverIp,
                          host: _userModel?.user?.host,
                        ),
                        0.3,
                      ),
                      const SizedBox(height: 24),
                      // 设置选项
                      _buildAnimatedSettingsSection(),
                      const SizedBox(height: 100), // 底部导航栏空间
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  /// 通用动画包装器
  Widget _buildAnimated(Widget child, double delay) {
    return FadeTransition(
      opacity: _animationController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _animationController,
          curve: Interval(delay, 1.0, curve: Curves.easeOut),
        )),
        child: child,
      ),
    );
  }

  Widget _buildAnimatedSettingsSection() {
    final settingsItems = [
      _SettingsGridItemData(
        icon: Icons.dns_rounded,
        title: 'Web Server',
        color: AppColors.primary,
      ),
      _SettingsGridItemData(
        icon: Icons.person_rounded,
        title: 'Profile',
        color: AppColors.orange,
      ),
      _SettingsGridItemData(
        icon: Icons.storage_rounded,
        title: 'Remote Servers',
        color: AppColors.purple,
      ),
      _SettingsGridItemData(
        icon: Icons.people_rounded,
        title: 'Users',
        color: AppColors.cyan,
      ),
      _SettingsGridItemData(
        icon: Icons.key_rounded,
        title: 'SSH Keys',
        color: AppColors.green,
      ),
      _SettingsGridItemData(
        icon: Icons.smart_toy_rounded,
        title: 'AI',
        color: AppColors.magenta,
      ),
      _SettingsGridItemData(
        icon: Icons.code_rounded,
        title: 'Git',
        color: AppColors.volcano,
      ),
      _SettingsGridItemData(
        icon: Icons.inventory_2_rounded,
        title: 'Registry',
        color: AppColors.geekblue,
      ),
      _SettingsGridItemData(
        icon: Icons.cloud_upload_rounded,
        title: 'S3 Destinations',
        color: AppColors.gold,
      ),
      _SettingsGridItemData(
        icon: Icons.verified_user_rounded,
        title: 'Certificates',
        color: AppColors.lime,
      ),
      _SettingsGridItemData(
        icon: Icons.hub_rounded,
        title: 'Cluster',
        color: AppColors.pink,
      ),
      _SettingsGridItemData(
        icon: Icons.notifications_rounded,
        title: 'Notifications',
        color: AppColors.red,
      ),
      _SettingsGridItemData(
        icon: Icons.palette_rounded,
        title: '主题设置',
        color: AppColors.purple,
      ),
      _SettingsGridItemData(
        icon: Icons.language_rounded,
        title: '语言设置',
        color: AppColors.cyan,
      ),
      _SettingsGridItemData(
        icon: Icons.help_outline_rounded,
        title: '帮助中心',
        color: AppColors.green,
      ),
      _SettingsGridItemData(
        icon: Icons.info_outline_rounded,
        title: '关于',
        color: AppColors.geekblue,
      ),
      _SettingsGridItemData(
        icon: Icons.logout_rounded,
        title: '退出登录',
        color: AppColors.red,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text(
            '设置与管理',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildAnimated(
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.95,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: settingsItems.length,
            itemBuilder: (context, index) {
              final item = settingsItems[index];
              return SettingsGridItem(
                icon: item.icon,
                title: item.title,
                color: item.color,
                onTap: () {
                  // TODO: 处理点击事件
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('点击了 ${item.title}'),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              );
            },
          ),
          0.4,
        ),
      ],
    );
  }
}

/// 宫格设置项数据模型
class _SettingsGridItemData {
  final IconData icon;
  final String title;
  final Color color;

  const _SettingsGridItemData({
    required this.icon,
    required this.title,
    required this.color,
  });
}
