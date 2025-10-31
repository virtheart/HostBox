import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../widgets/common/index.dart';
import 'widgets/database_card.dart';

/// 数据库管理页面
class DatabasesPage extends StatefulWidget {
  const DatabasesPage({super.key});

  @override
  State<DatabasesPage> createState() => _DatabasesPageState();
}

class _DatabasesPageState extends State<DatabasesPage> {
  String _selectedType = 'all';
  
  // TODO: 替换为实际的 API 数据
  final List<Map<String, dynamic>> _mockDatabases = [
    {
      'name': 'MySQL',
      'instance': 'production-db',
      'version': '8.0',
      'status': 'running',
      'type': 'mysql',
      'color': AppColors.orange,
      'icon': Icons.storage,
    },
    {
      'name': 'PostgreSQL',
      'instance': 'main-postgres',
      'version': '14.5',
      'status': 'running',
      'type': 'postgresql',
      'color': AppColors.geekblue,
      'icon': Icons.storage,
    },
    {
      'name': 'Redis',
      'instance': 'cache-redis',
      'version': '7.0',
      'status': 'running',
      'type': 'redis',
      'color': AppColors.red,
      'icon': Icons.flash_on,
    },
    {
      'name': 'MongoDB',
      'instance': 'document-db',
      'version': '6.0',
      'status': 'stopped',
      'type': 'mongodb',
      'color': AppColors.green,
      'icon': Icons.storage,
    },
    {
      'name': 'MariaDB',
      'instance': 'backup-db',
      'version': '10.8',
      'status': 'running',
      'type': 'mariadb',
      'color': AppColors.purple,
      'icon': Icons.storage,
    },
  ];

  List<Map<String, dynamic>> get _filteredDatabases {
    if (_selectedType == 'all') return _mockDatabases;
    return _mockDatabases
        .where((db) => db['type'] == _selectedType)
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
                      'databases_title'.tr,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            // TODO: 显示创建数据库对话框
                            Get.snackbar(
                              '提示',
                              '创建数据库功能即将推出',
                              snackPosition: SnackPosition.TOP,
                              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                              colorText: AppColors.primary,
                              borderRadius: 12,
                              margin: const EdgeInsets.all(16),
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_circle_outline,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  '新建',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // 数据库类型标签
              _buildTypeTabs(),
              
              const SizedBox(height: 16),
              
              // 数据库列表
              Expanded(
                child: _filteredDatabases.isEmpty
                    ? EmptyState(
                        icon: Icons.storage_outlined,
                        message: 'databases_no_data'.tr,
                        description: 'databases_type_empty'.tr,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(
                          left: 16,
                          right: 16,
                          bottom: 100, // 为底部导航栏留出空间
                        ),
                        itemCount: _filteredDatabases.length,
                        itemBuilder: (context, index) {
                          final db = _filteredDatabases[index];
                          return DatabaseCard(
                            name: db['name'],
                            instance: db['instance'],
                            version: db['version'],
                            status: db['status'],
                            type: db['type'],
                            color: db['color'],
                            icon: db['icon'],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeTabs() {
    final types = [
      {'id': 'all', 'label': 'databases_all'.tr},
      {'id': 'mysql', 'label': 'MySQL'},
      {'id': 'postgresql', 'label': 'PostgreSQL'},
      {'id': 'redis', 'label': 'Redis'},
      {'id': 'mongodb', 'label': 'MongoDB'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: types.map((type) {
          final isSelected = _selectedType == type['id'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(type['label']!),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedType = type['id']!;
                  });
                }
              },
              selectedColor: AppColors.primary.withValues(alpha: 0.2),
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              side: BorderSide(
                color: isSelected 
                    ? AppColors.primary 
                    : AppColors.textSecondary.withValues(alpha: 0.2),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
