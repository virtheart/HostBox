import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../widgets/common/index.dart';
import 'widgets/app_card.dart';

/// 应用管理页面
class AppsPage extends StatefulWidget {
  const AppsPage({super.key});

  @override
  State<AppsPage> createState() => _AppsPageState();
}

class _AppsPageState extends State<AppsPage> {
  String _searchQuery = '';
  
  // TODO: 替换为实际的 API 数据
  final List<Map<String, dynamic>> _mockApps = [
    {
      'name': 'Web App',
      'status': 'running',
      'type': 'web',
      'icon': Icons.web,
      'color': AppColors.green,
    },
    {
      'name': 'API Server',
      'status': 'running',
      'type': 'api',
      'icon': Icons.api,
      'color': AppColors.geekblue,
    },
    {
      'name': 'Frontend',
      'status': 'stopped',
      'type': 'frontend',
      'icon': Icons.dashboard,
      'color': AppColors.cyan,
    },
    {
      'name': 'Backend',
      'status': 'running',
      'type': 'backend',
      'icon': Icons.dns,
      'color': AppColors.purple,
    },
  ];

  List<Map<String, dynamic>> get _filteredApps {
    if (_searchQuery.isEmpty) return _mockApps;
    return _mockApps
        .where((app) =>
            app['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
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
          child: Column(
            children: [
              // 页面标题
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'apps_title'.tr,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () {
                            // TODO: 添加应用
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.filter_list),
                          onPressed: () {
                            // TODO: 筛选
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // 搜索框
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'apps_search_hint'.tr,
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // 应用列表
              Expanded(
                child: _filteredApps.isEmpty
                    ? EmptyState(
                        icon: Icons.apps,
                        message: 'apps_not_found'.tr,
                        description: 'apps_search_tip'.tr,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(
                          left: 16,
                          right: 16,
                          bottom: 100, // 为底部导航栏留出空间
                        ),
                        itemCount: _filteredApps.length,
                        itemBuilder: (context, index) {
                          final app = _filteredApps[index];
                          return AppCard(
                            name: app['name'],
                            status: app['status'],
                            type: app['type'],
                            icon: app['icon'],
                            color: app['color'],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'apps_fab',
        onPressed: () {
          // TODO: 创建应用
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add),
      ),
    );
  }
}
