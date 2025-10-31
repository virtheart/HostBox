/// Swarm 集群翻译
class SwarmTranslations {
  static Map<String, Map<String, String>> translations = {
    'zh_CN': {
      // Tab 标签
      'swarm_tab_server': '服务器监控',
      'swarm_tab_cluster': 'Swarm 集群',
      
      // 集群概览
      'swarm_cluster_overview': '集群概览',
      'swarm_total_nodes': '总节点数',
      'swarm_manager_nodes': 'Manager 节点',
      'swarm_worker_nodes': 'Worker 节点',
      'swarm_online_nodes': '在线节点',
      'swarm_cluster_healthy': '集群健康',
      'swarm_cluster_warning': '集群警告',
      'swarm_cluster_error': '集群异常',
      
      // 节点列表
      'swarm_nodes_list': '节点列表',
      'swarm_node_details': '节点详情',
      'swarm_node_apps': '节点应用',
      'swarm_no_nodes': '暂无集群节点',
      'swarm_no_nodes_desc': '当前没有 Swarm 集群节点',
      'swarm_loading_nodes': '加载节点中...',
      
      // 节点信息
      'swarm_node_id': '节点 ID',
      'swarm_node_hostname': '主机名',
      'swarm_node_role': '角色',
      'swarm_node_status': '状态',
      'swarm_node_availability': '可用性',
      'swarm_node_ip': 'IP 地址',
      'swarm_node_cpu': 'CPU',
      'swarm_node_memory': '内存',
      'swarm_node_created': '创建时间',
      'swarm_node_updated': '更新时间',
      
      // 角色
      'swarm_role_manager': 'Manager',
      'swarm_role_worker': 'Worker',
      'swarm_role_unknown': '未知',
      'swarm_role_leader': 'Leader',
      
      // 状态
      'swarm_status_ready': '就绪',
      'swarm_status_down': '离线',
      'swarm_status_unknown': '未知',
      
      // 可用性
      'swarm_availability_active': '活跃',
      'swarm_availability_pause': '暂停',
      'swarm_availability_drain': '排空',
      'swarm_availability_unknown': '未知',
      
      // 操作
      'swarm_manage_cluster': '管理集群',
      'swarm_add_node': '添加节点',
      'swarm_add_worker': '添加 Worker',
      'swarm_add_manager': '添加 Manager',
      'swarm_remove_node': '移除节点',
      'swarm_view_apps': '查看应用',
      'swarm_refresh': '刷新',
      
      // 集群管理页面
      'cluster_manage_title': '集群管理',
      'cluster_nodes_list': '集群节点',
      'cluster_add_nodes_title': '添加节点',
      'swarm_nodes_count': '@count 个节点',
      'cluster_add_worker': '添加 Worker 节点',
      'cluster_add_manager': '添加 Manager 节点',
      'cluster_load_nodes_failed': '加载节点列表失败',
      'cluster_generate_command': '生成命令',
      'cluster_join_command': '加入集群命令',
      'cluster_copy_command': '复制命令',
      'cluster_command_hint': '在目标节点上执行此命令以加入集群',
      'cluster_command_generated': '命令已生成',
      'cluster_command_generate_failed': '命令生成失败',
      'cluster_command_copied': '命令已复制到剪贴板',
      'cluster_api_not_available': '该功能暂不可用，请检查 Dokploy 版本或 Swarm 配置',
      
      // 添加节点对话框
      'swarm_add_node_title': '添加集群节点',
      'swarm_node_type': '节点类型',
      'swarm_node_ip_label': '节点 IP 地址',
      'swarm_node_ip_hint': '输入节点的 IP 地址',
      'swarm_join_token_label': '加入令牌',
      'swarm_join_token_hint': '输入 Swarm 加入令牌',
      'swarm_add_node_confirm': '添加节点',
      'swarm_add_node_cancel': '取消',
      
      // 移除节点对话框
      'swarm_remove_node_title': '移除节点',
      'swarm_remove_node_confirm': '确认移除',
      'swarm_remove_node_message': '确定要移除节点 @nodeName 吗？',
      'swarm_remove_force': '强制移除',
      
      // 提示消息
      'swarm_msg_node_added': '节点添加成功',
      'swarm_msg_node_removed': '节点移除成功',
      'swarm_msg_node_add_failed': '节点添加失败',
      'swarm_msg_node_remove_failed': '节点移除失败',
      'swarm_msg_loading_failed': '加载节点失败',
      'swarm_msg_no_cluster': '未检测到 Swarm 集群',
      
      // 统计
      'swarm_stats_apps': '应用',
      'swarm_stats_services': '服务',
      'swarm_stats_containers': '容器',
      
      // API 测试页面
      'swarm_api_test_title': 'Swarm API 测试',
      'swarm_api_test_select_api': '选择要测试的接口：',
      'swarm_api_test_run': '测试接口',
      'swarm_api_test_running': '测试中...',
      'swarm_api_test_response': '响应结果：',
      'swarm_api_test_copy_response': '复制响应',
      'swarm_api_test_no_response': '点击"测试接口"按钮查看响应...',
      'swarm_api_test_copied': '已复制',
      'swarm_api_test_copied_msg': '响应内容已复制到剪贴板',
      'swarm_api_get_nodes': '获取 Swarm 节点列表',
      'cluster_api_get_nodes': '获取 Cluster 节点列表',
    },
    'en_US': {
      // Tab labels
      'swarm_tab_server': 'Server Monitor',
      'swarm_tab_cluster': 'Swarm Cluster',
      
      // Cluster overview
      'swarm_cluster_overview': 'Cluster Overview',
      'swarm_total_nodes': 'Total Nodes',
      'swarm_manager_nodes': 'Manager Nodes',
      'swarm_worker_nodes': 'Worker Nodes',
      'swarm_online_nodes': 'Online Nodes',
      'swarm_cluster_healthy': 'Cluster Healthy',
      'swarm_cluster_warning': 'Cluster Warning',
      'swarm_cluster_error': 'Cluster Error',
      
      // Node list
      'swarm_nodes_list': 'Nodes List',
      'swarm_node_details': 'Node Details',
      'swarm_node_apps': 'Node Apps',
      'swarm_no_nodes': 'No Nodes',
      'swarm_no_nodes_desc': 'No Swarm cluster nodes available',
      'swarm_loading_nodes': 'Loading nodes...',
      
      // Node information
      'swarm_node_id': 'Node ID',
      'swarm_node_hostname': 'Hostname',
      'swarm_node_role': 'Role',
      'swarm_node_status': 'Status',
      'swarm_node_availability': 'Availability',
      'swarm_node_ip': 'IP Address',
      'swarm_node_cpu': 'CPU',
      'swarm_node_memory': 'Memory',
      'swarm_node_created': 'Created',
      'swarm_node_updated': 'Updated',
      
      // Roles
      'swarm_role_manager': 'Manager',
      'swarm_role_worker': 'Worker',
      'swarm_role_unknown': 'Unknown',
      'swarm_role_leader': 'Leader',
      
      // Status
      'swarm_status_ready': 'Ready',
      'swarm_status_down': 'Down',
      'swarm_status_unknown': 'Unknown',
      
      // Availability
      'swarm_availability_active': 'Active',
      'swarm_availability_pause': 'Pause',
      'swarm_availability_drain': 'Drain',
      'swarm_availability_unknown': 'Unknown',
      
      // Actions
      'swarm_manage_cluster': 'Manage Cluster',
      'swarm_add_node': 'Add Node',
      'swarm_add_worker': 'Add Worker',
      'swarm_add_manager': 'Add Manager',
      'swarm_remove_node': 'Remove Node',
      'swarm_view_apps': 'View Apps',
      'swarm_refresh': 'Refresh',
      
      // Cluster manage page
      'cluster_manage_title': 'Cluster Management',
      'cluster_nodes_list': 'Cluster Nodes',
      'cluster_add_nodes_title': 'Add Nodes',
      'swarm_nodes_count': '@count nodes',
      'cluster_add_worker': 'Add Worker Node',
      'cluster_add_manager': 'Add Manager Node',
      'cluster_load_nodes_failed': 'Failed to load nodes',
      'cluster_generate_command': 'Generate Command',
      'cluster_join_command': 'Cluster Join Command',
      'cluster_copy_command': 'Copy Command',
      'cluster_command_hint': 'Execute this command on the target node to join the cluster',
      'cluster_command_generated': 'Command generated successfully',
      'cluster_command_generate_failed': 'Failed to generate command',
      'cluster_command_copied': 'Command copied to clipboard',
      'cluster_api_not_available': 'This feature is not available. Please check Dokploy version or Swarm configuration',
      
      // Add node dialog
      'swarm_add_node_title': 'Add Cluster Node',
      'swarm_node_type': 'Node Type',
      'swarm_node_ip_label': 'Node IP Address',
      'swarm_node_ip_hint': 'Enter node IP address',
      'swarm_join_token_label': 'Join Token',
      'swarm_join_token_hint': 'Enter Swarm join token',
      'swarm_add_node_confirm': 'Add Node',
      'swarm_add_node_cancel': 'Cancel',
      
      // Remove node dialog
      'swarm_remove_node_title': 'Remove Node',
      'swarm_remove_node_confirm': 'Confirm Remove',
      'swarm_remove_node_message': 'Are you sure to remove node @nodeName?',
      'swarm_remove_force': 'Force Remove',
      
      // Messages
      'swarm_msg_node_added': 'Node added successfully',
      'swarm_msg_node_removed': 'Node removed successfully',
      'swarm_msg_node_add_failed': 'Failed to add node',
      'swarm_msg_node_remove_failed': 'Failed to remove node',
      'swarm_msg_loading_failed': 'Failed to load nodes',
      'swarm_msg_no_cluster': 'No Swarm cluster detected',
      
      // Statistics
      'swarm_stats_apps': 'Apps',
      'swarm_stats_services': 'Services',
      'swarm_stats_containers': 'Containers',
      
      // API Test Page
      'swarm_api_test_title': 'Swarm API Test',
      'swarm_api_test_select_api': 'Select API to test:',
      'swarm_api_test_run': 'Test API',
      'swarm_api_test_running': 'Testing...',
      'swarm_api_test_response': 'Response:',
      'swarm_api_test_copy_response': 'Copy Response',
      'swarm_api_test_no_response': 'Click "Test API" button to view response...',
      'swarm_api_test_copied': 'Copied',
      'swarm_api_test_copied_msg': 'Response content copied to clipboard',
      'swarm_api_get_nodes': 'Get Swarm Nodes List',
      'cluster_api_get_nodes': 'Get Cluster Nodes List',
    },
  };
}

