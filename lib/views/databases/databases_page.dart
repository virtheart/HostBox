import 'package:flutter/material.dart';
import '../../config/app_colors.dart';

/// 数据库管理页面
class DatabasesPage extends StatelessWidget {
  const DatabasesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.purple.withValues(alpha: 0.1),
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
              _buildPageHeader(context),
              const SizedBox(height: 24),
          // 数据库类型标签
          _buildDatabaseTypeTabs(),
          const SizedBox(height: 16),
          
          // 数据库列表
          _buildDatabaseCard('MySQL', 'production-db', '5.7', AppColors.orange, Icons.storage),
          const SizedBox(height: 12),
          _buildDatabaseCard('PostgreSQL', 'main-postgres', '14.5', AppColors.geekblue, Icons.storage),
          const SizedBox(height: 12),
          _buildDatabaseCard('Redis', 'cache-redis', '7.0', AppColors.red, Icons.flash_on),
          const SizedBox(height: 12),
          _buildDatabaseCard('MongoDB', 'document-db', '6.0', AppColors.green, Icons.storage),
          const SizedBox(height: 12),
          _buildDatabaseCard('MariaDB', 'backup-db', '10.8', AppColors.purple, Icons.storage),
          const SizedBox(height: 100), // 底部导航栏空间
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'databases_fab',
        onPressed: () {
          // TODO: 创建数据库
        },
        backgroundColor: AppColors.purple,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildPageHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            '数据库',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () {
              // TODO: 添加数据库
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDatabaseTypeTabs() {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildTypeChip('全部', true),
          const SizedBox(width: 8),
          _buildTypeChip('MySQL', false),
          const SizedBox(width: 8),
          _buildTypeChip('PostgreSQL', false),
          const SizedBox(width: 8),
          _buildTypeChip('Redis', false),
          const SizedBox(width: 8),
          _buildTypeChip('MongoDB', false),
          const SizedBox(width: 8),
          _buildTypeChip('MariaDB', false),
        ],
      ),
    );
  }

  Widget _buildTypeChip(String label, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.purple : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? AppColors.purple : AppColors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : AppColors.textPrimary,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildDatabaseCard(String type, String name, String version, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$name · v$version',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '运行中',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.green,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

