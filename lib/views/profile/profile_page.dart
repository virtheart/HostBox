import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../widgets/profile/profile_header.dart';
import '../../widgets/profile/user_card.dart';
import '../../widgets/profile/stats_row.dart';
import '../../widgets/profile/settings_group.dart';

/// 个人中心页面
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _animationController.forward();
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
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              // 页面标题
              _buildAnimated(const ProfileHeader(), 0),
              const SizedBox(height: 24),
              // 用户信息卡片
              _buildAnimated(const UserCard(), 0.2),
              const SizedBox(height: 20),
              // 统计卡片
              _buildAnimated(const StatsRow(
                projectCount: 3,
                appCount: 8,
                containerCount: 15,
              ), 0.3),
              const SizedBox(height: 24),
              // 设置选项
              _buildAnimatedSettingsSection(),
              const SizedBox(height: 100), // 底部导航栏空间
            ],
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
    final settings = [
      const SettingItemData(
        icon: Icons.key_rounded,
        title: 'API 配置',
        subtitle: 'Dokploy API 密钥管理',
        color: AppColors.orange,
      ),
      const SettingItemData(
        icon: Icons.notifications_rounded,
        title: '通知设置',
        subtitle: '管理推送通知',
        color: AppColors.magenta,
      ),
      const SettingItemData(
        icon: Icons.palette_rounded,
        title: '主题设置',
        subtitle: '切换深色/浅色模式',
        color: AppColors.purple,
      ),
      const SettingItemData(
        icon: Icons.language_rounded,
        title: '语言设置',
        subtitle: '选择语言',
        color: AppColors.cyan,
      ),
    ];

    final others = [
      const SettingItemData(
        icon: Icons.help_outline_rounded,
        title: '帮助中心',
        subtitle: '查看文档和常见问题',
        color: AppColors.green,
      ),
      const SettingItemData(
        icon: Icons.info_outline_rounded,
        title: '关于',
        subtitle: 'Dokploy Mobile v1.0.0',
        color: AppColors.geekblue,
      ),
      const SettingItemData(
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
            '设置',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildAnimated(SettingsGroup(items: settings), 0.4),
        const SizedBox(height: 24),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text(
            '其他',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildAnimated(SettingsGroup(items: others), 0.6),
      ],
    );
  }
}

