import 'package:flutter/material.dart';
import 'setting_item.dart';

/// 设置项数据模型
class SettingItemData {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  const SettingItemData({
    required this.icon,
    required this.title,
    this.subtitle = '',
    required this.color,
    this.onTap,
  });
}

/// 设置分组
class SettingsGroup extends StatelessWidget {
  final List<SettingItemData> items;

  const SettingsGroup({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return SettingItem(
            icon: item.icon,
            title: item.title,
            subtitle: item.subtitle,
            color: item.color,
            showDivider: index < items.length - 1,
            onTap: item.onTap,
          );
        }).toList(),
      ),
    );
  }
}

