/// 服务详情翻译
class ServiceTranslations {
  static const Map<String, String> zhCN = {
    // General 标签页 - Provider 部分
    'service_provider_title': 'Provider',
    'service_provider_subtitle': '选择代码来源',
    'service_provider_github': 'Github',
    'service_provider_gitlab': 'Gitlab',
    'service_provider_bitbucket': 'Bitbucket',
    'service_provider_gitea': 'Gitea',
    'service_provider_docker': 'Docker',
    'service_provider_git': 'Git',
    'service_provider_drop': 'Drop',
    'service_docker_image': 'Docker 镜像',
    'service_docker_image_hint': 'registry.example.com/image:tag',
    'service_registry_url': '仓库 URL',
    'service_registry_url_hint': 'Registry URL',
    'service_username': '用户名',
    'service_username_hint': 'Username',
    'service_password': '密码',
    'service_password_hint': 'Password',
    
    // Drop Provider 部分
    'service_drop_build_path': 'Build Path',
    'service_drop_build_path_hint': '/app/build',
    'service_drop_zip_file': 'Zip File',
    'service_drop_upload_title': 'Drop files or click here',
    'service_drop_upload_subtitle': '拖放文件或点击上传',
    'service_drop_upload_coming_soon': '文件上传功能即将推出',
    
    // Git Provider 部分
    'service_git_repository_url': 'Repository URL',
    'service_git_repository_url_hint': 'git@github.com:user/repo.git',
    'service_git_branch': 'Branch',
    'service_git_branch_hint': 'main',
    'service_git_build_path': 'Build Path',
    'service_git_build_path_hint': '/',
    'service_git_watch_paths': 'Watch Paths',
    'service_git_watch_paths_hint': 'Enter a path to watch (e.g., src/**, dist/*.js)',
    'service_git_enable_submodules': 'Enable Submodules',
    'service_git_add_ssh_key': 'Add SSH Key',
    
    // General 标签页 - Build Type 部分
    'service_build_type_title': 'Build Type',
    'service_build_type_subtitle': '选择代码构建方式',
    'service_build_type_info': 'Builders 可能会消耗大量内存和 CPU 资源（推荐：4GB+ 内存和 2+ CPU 核心）。对于生产环境，请查看我们的生产指南以获取最佳实践和优化建议。当您有足够的资源时，Builders 适用于开发和原型设计。',
    'service_build_type_dockerfile': 'Dockerfile',
    'service_build_type_railpack': 'Railpack',
    'service_build_type_nixpacks': 'Nixpacks',
    'service_build_type_heroku': 'Heroku Buildpacks',
    'service_build_type_paketo': 'Paketo Buildpacks',
    'service_build_type_static': 'Static',
    'service_build_type_label': 'Build Type',
    
    // Dockerfile 特定字段
    'service_dockerfile': 'Docker File',
    'service_dockerfile_hint': 'Path of your docker file',
    'service_docker_context_path': 'Docker Context Path',
    'service_docker_context_path_hint': 'Path of your docker context (default: .)',
    'service_docker_build_stage': 'Docker Build Stage',
    'service_docker_build_stage_hint': 'E.g. production',
    'service_docker_build_stage_desc': '允许您在多阶段 Dockerfile 中定位特定阶段。如果为空，Docker 默认构建最后定义的阶段。',
    
    // Railpack 特定字段
    'service_railpack_version': 'Railpack Version',
    'service_railpack_version_hint': 'Railpack Version',
    
    // Nixpacks 特定字段
    'service_publish_directory': 'Publish Directory',
    'service_publish_directory_hint': 'Publish Directory',
    'service_publish_directory_desc': '允许您在构建阶段后通过 NGINX 提供单个目录。如果最终构建资源应作为静态站点提供，则很有用。',
    
    // Heroku Buildpacks 特定字段
    'service_heroku_version': 'Heroku Version (Optional)',
    'service_heroku_version_hint': 'Heroku Version (Default: 24)',
    
    // Static 特定字段
    'service_static_spa': 'Single Page Application (SPA)',
    
    // General 标签页 - 数据库凭证部分
    'service_internal_credentials': 'Internal Credentials',
    'service_external_credentials': 'External Credentials',
    'service_db_user': '用户',
    'service_db_password': '密码',
    'service_db_internal_port': '内部端口（容器）',
    'service_db_internal_host': '内部主机',
    'service_db_connection_url': '内部连接 URL',
    'service_db_external_port': '外部端口（互联网）',
    'service_db_external_desc': '为了使数据库可以通过互联网访问，您必须设置一个端口，并确保该端口没有被其他应用程序或数据库使用',
    
    // 通用按钮和标签
    'service_save': '保存',
    'service_new_label': 'New',
    
    // 成功/错误消息
    'service_provider_save_success': 'Provider 配置已保存',
    'service_build_type_save_success': 'Build Type 配置已保存',
    'service_db_credentials_save_success': '外部端口配置已保存',
    'service_save_error': '保存失败',
    'service_copy_success': '已复制到剪贴板',
    
    // Git Provider 空状态
    'service_git_provider_empty_message': '要使用 GitHub 部署，您需要先配置您的账户。请前往设置进行配置。',
    'service_git_provider_settings_button': '前往设置',
    
    // Domains 标签页
    'domains_empty_title': '暂无域名',
    'domains_empty_desc': '还没有为此服务配置任何域名',
    'domains_count': '个域名',
    'domains_port': '端口',
    'domains_validate': 'Validate DNS',
    'domains_validating': 'Validating...',
    'domains_valid': 'DNS Valid',
    
    // Environment Tab
    'environment_title': 'Environment Settings',
    'environment_subtitle': 'You can add environment variables to your resource.',
    'environment_hint': 'NODE_ENV=production\nPORT=3000',
    'environment_save_success': '环境变量已保存',
    
    // Preview Deployments Tab
    'preview_disabled_message': 'Preview deployments are disabled for this application, please enable it',
    'preview_enabled_message': 'See all the preview deployments',
    'preview_configure': 'Configure',
    'preview_settings': 'Settings',
    
    // Preview Deployment Settings
    'preview_settings_title': 'Preview Deployment Settings',
    'preview_settings_subtitle': 'Adjust the settings for preview deployments of this application, including environment variables, build options, and deployment rules.',
    'preview_wildcard_domain': 'Wildcard Domain',
    'preview_path': 'Preview Path',
    'preview_port': 'Port',
    'preview_labels': 'Preview Labels',
    'preview_labels_hint': 'No labels added yet',
    'preview_labels_input_hint': 'Enter a label (e.g. enhancements, needs-review)',
    'preview_limit': 'Preview Limit',
    'preview_https_desc': 'Automatically provision SSL Certificate.',
    'preview_enable_title': 'Enable preview deployments',
    'preview_enable_desc': 'Enable or disable preview deployments for this application.',
    'preview_collaborator_title': 'Require Collaborator Permissions',
    'preview_collaborator_desc': 'Require collaborator permissions to preview deployments, valid roles are:',
    'preview_collaborator_roles': 'Valid roles:',
    'preview_environment_title': 'Environment Settings',
    'preview_environment_desc': 'You can add environment variables to your resource.',
    'preview_environment_hint': 'API_KEY=value\nDEBUG=true',
    'preview_save_success': 'Preview 设置已保存',
    
    // Monitoring Tab
    'monitoring_title': 'Monitoring',
    'monitoring_subtitle': 'Watch the usage of your server in the current app',
    'monitoring_no_data': '暂无监控数据',
    'monitoring_no_data_points': '无数据',
    
    // DNS Configuration Dialog
    'dns_config_guide_title': 'DNS 配置指南',
    'dns_config_guide_subtitle': '按照以下步骤为 {domain} 配置 DNS 记录',
    'dns_config_info': '要使您的域名可访问，您需要在域名提供商（例如 Cloudflare、GoDaddy、Namecheap）处配置 DNS 记录。',
    'dns_config_step1_title': '添加 A 记录',
    'dns_config_step1_desc': '创建一条将您的域名指向服务器 IP 地址的 A 记录：',
    'dns_config_step2_title': '验证配置',
    'dns_config_step2_desc': '配置 DNS 记录后：',
    'dns_config_verify_wait': '等待 DNS 传播',
    'dns_config_verify_wait_time': '（通常需要 15-30 分钟）',
    'dns_config_verify_test': '通过访问以下地址测试您的域名：',
    'dns_config_verify_dns_lookup': '使用 DNS 查询工具验证您的记录',
    'dns_config_copy': '复制到剪贴板',
    'dns_config_copied': '已复制到剪贴板',
  };
  
  static const Map<String, String> enUS = {
    // General Tab - Provider Section
    'service_provider_title': 'Provider',
    'service_provider_subtitle': 'Select the source of your code',
    'service_provider_github': 'Github',
    'service_provider_gitlab': 'Gitlab',
    'service_provider_bitbucket': 'Bitbucket',
    'service_provider_gitea': 'Gitea',
    'service_provider_docker': 'Docker',
    'service_provider_git': 'Git',
    'service_provider_drop': 'Drop',
    'service_docker_image': 'Docker Image',
    'service_docker_image_hint': 'registry.example.com/image:tag',
    'service_registry_url': 'Registry URL',
    'service_registry_url_hint': 'Registry URL',
    'service_username': 'Username',
    'service_username_hint': 'Username',
    'service_password': 'Password',
    'service_password_hint': 'Password',
    
    // Drop Provider Section
    'service_drop_build_path': 'Build Path',
    'service_drop_build_path_hint': '/app/build',
    'service_drop_zip_file': 'Zip File',
    'service_drop_upload_title': 'Drop files or click here',
    'service_drop_upload_subtitle': 'Drag and drop or click to upload',
    'service_drop_upload_coming_soon': 'File upload feature coming soon',
    
    // Git Provider Section
    'service_git_repository_url': 'Repository URL',
    'service_git_repository_url_hint': 'git@github.com:user/repo.git',
    'service_git_branch': 'Branch',
    'service_git_branch_hint': 'main',
    'service_git_build_path': 'Build Path',
    'service_git_build_path_hint': '/',
    'service_git_watch_paths': 'Watch Paths',
    'service_git_watch_paths_hint': 'Enter a path to watch (e.g., src/**, dist/*.js)',
    'service_git_enable_submodules': 'Enable Submodules',
    'service_git_add_ssh_key': 'Add SSH Key',
    
    // General Tab - Build Type Section
    'service_build_type_title': 'Build Type',
    'service_build_type_subtitle': 'Select the way of building your code',
    'service_build_type_info': 'Builders can consume significant memory and CPU resources (recommended: 4+ GB RAM and 2+ CPU cores). For production environments, please review our Production Guide for best practices and optimization recommendations. Builders are suitable for development and prototyping purposes when you have sufficient resources available.',
    'service_build_type_dockerfile': 'Dockerfile',
    'service_build_type_railpack': 'Railpack',
    'service_build_type_nixpacks': 'Nixpacks',
    'service_build_type_heroku': 'Heroku Buildpacks',
    'service_build_type_paketo': 'Paketo Buildpacks',
    'service_build_type_static': 'Static',
    'service_build_type_label': 'Build Type',
    
    // Dockerfile Specific Fields
    'service_dockerfile': 'Docker File',
    'service_dockerfile_hint': 'Path of your docker file',
    'service_docker_context_path': 'Docker Context Path',
    'service_docker_context_path_hint': 'Path of your docker context (default: .)',
    'service_docker_build_stage': 'Docker Build Stage',
    'service_docker_build_stage_hint': 'E.g. production',
    'service_docker_build_stage_desc': 'Allows you to target a specific stage in a Multi-stage Dockerfile. If empty, Docker defaults to build the last defined stage.',
    
    // Railpack Specific Fields
    'service_railpack_version': 'Railpack Version',
    'service_railpack_version_hint': 'Railpack Version',
    
    // Nixpacks Specific Fields
    'service_publish_directory': 'Publish Directory',
    'service_publish_directory_hint': 'Publish Directory',
    'service_publish_directory_desc': 'Allows you to serve a single directory via NGINX after the build phase. Useful if the final build assets should be served as a static site.',
    
    // Heroku Buildpacks Specific Fields
    'service_heroku_version': 'Heroku Version (Optional)',
    'service_heroku_version_hint': 'Heroku Version (Default: 24)',
    
    // Static Specific Fields
    'service_static_spa': 'Single Page Application (SPA)',
    
    // General Tab - Database Credentials Section
    'service_internal_credentials': 'Internal Credentials',
    'service_external_credentials': 'External Credentials',
    'service_db_user': 'User',
    'service_db_password': 'Password',
    'service_db_internal_port': 'Internal Port (Container)',
    'service_db_internal_host': 'Internal Host',
    'service_db_connection_url': 'Internal Connection URL',
    'service_db_external_port': 'External Port (Internet)',
    'service_db_external_desc': 'In order to make the database reachable through the internet, you must set a port and ensure that the port is not being used by another application or database',
    
    // Common Buttons and Labels
    'service_save': 'Save',
    'service_new_label': 'New',
    
    // Success/Error Messages
    'service_provider_save_success': 'Provider configuration saved',
    'service_build_type_save_success': 'Build Type configuration saved',
    'service_db_credentials_save_success': 'External port configuration saved',
    'service_save_error': 'Save failed',
    'service_copy_success': 'Copied to clipboard',
    
    // Git Provider Empty State
    'service_git_provider_empty_message': 'To deploy using GitHub, you need to configure your account first. Please, go to Settings to do so.',
    'service_git_provider_settings_button': 'Go to Settings',
    
    // Domains Tab
    'domains_empty_title': 'No Domains',
    'domains_empty_desc': 'No domains configured for this service yet',
    'domains_count': 'domains',
    'domains_port': 'Port',
    'domains_validate': 'Validate DNS',
    'domains_validating': 'Validating...',
    'domains_valid': 'DNS Valid',
    
    // Environment Tab
    'environment_title': 'Environment Settings',
    'environment_subtitle': 'You can add environment variables to your resource.',
    'environment_hint': 'NODE_ENV=production\nPORT=3000',
    'environment_save_success': 'Environment variables saved successfully',
    
    // Preview Deployments Tab
    'preview_disabled_message': 'Preview deployments are disabled for this application, please enable it',
    'preview_enabled_message': 'See all the preview deployments',
    'preview_configure': 'Configure',
    'preview_settings': 'Settings',
    
    // Preview Deployment Settings
    'preview_settings_title': 'Preview Deployment Settings',
    'preview_settings_subtitle': 'Adjust the settings for preview deployments of this application, including environment variables, build options, and deployment rules.',
    'preview_wildcard_domain': 'Wildcard Domain',
    'preview_path': 'Preview Path',
    'preview_port': 'Port',
    'preview_labels': 'Preview Labels',
    'preview_labels_hint': 'No labels added yet',
    'preview_labels_input_hint': 'Enter a label (e.g. enhancements, needs-review)',
    'preview_limit': 'Preview Limit',
    'preview_https_desc': 'Automatically provision SSL Certificate.',
    'preview_enable_title': 'Enable preview deployments',
    'preview_enable_desc': 'Enable or disable preview deployments for this application.',
    'preview_collaborator_title': 'Require Collaborator Permissions',
    'preview_collaborator_desc': 'Require collaborator permissions to preview deployments, valid roles are:',
    'preview_collaborator_roles': 'Valid roles:',
    'preview_environment_title': 'Environment Settings',
    'preview_environment_desc': 'You can add environment variables to your resource.',
    'preview_environment_hint': 'API_KEY=value\nDEBUG=true',
    'preview_save_success': 'Preview settings saved successfully',
    
    // Monitoring Tab
    'monitoring_title': 'Monitoring',
    'monitoring_subtitle': 'Watch the usage of your server in the current app',
    'monitoring_no_data': 'No monitoring data available',
    'monitoring_no_data_points': 'No data',
    
    // DNS Configuration Dialog
    'dns_config_guide_title': 'DNS Configuration Guide',
    'dns_config_guide_subtitle': 'Follow these steps to configure your DNS records for {domain}',
    'dns_config_info': 'To make your domain accessible, you need to configure your DNS records with your domain provider (e.g., Cloudflare, GoDaddy, Namecheap).',
    'dns_config_step1_title': 'Add A Record',
    'dns_config_step1_desc': 'Create an A record that points your domain to the server\'s IP address:',
    'dns_config_step2_title': 'Verify Configuration',
    'dns_config_step2_desc': 'After configuring your DNS records:',
    'dns_config_verify_wait': 'Wait for DNS propagation',
    'dns_config_verify_wait_time': '(usually 15-30 minutes)',
    'dns_config_verify_test': 'Test your domain by visiting:',
    'dns_config_verify_dns_lookup': 'Use a DNS lookup tool to verify your records',
    'dns_config_copy': 'Copy to clipboard',
    'dns_config_copied': 'Copied to clipboard',
  };
}

