import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../services/project_service.dart';
import '../../models/project_model.dart';
import '../../widgets/common/index.dart';
import 'widgets/project_grid_item.dart';

/// 项目列表页面
class ProjectsPage extends StatefulWidget {
  final Color? gradientColor;
  
  const ProjectsPage({
    super.key,
    this.gradientColor,
  });

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> with SingleTickerProviderStateMixin {
  final ProjectService _projectService = ProjectService();
  List<ProjectModel> _projects = [];
  bool _isLoading = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _loadProjects();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final projects = await _projectService.getAllProjects();
      if (mounted) {
        setState(() {
          _projects = projects;
        });
        _animationController.forward(from: 0);
      }
    } catch (e) {
      debugPrint('加载项目列表失败: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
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
              (widget.gradientColor ?? AppColors.geekblue).withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 页面头部
              PageHeader(
                title: 'projects_title'.tr,
                subtitle: 'projects_count'.trParams({'count': '${_projects.length}'}),
              ),
              const SizedBox(height: 20),
              // 项目网格
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _loadProjects,
                        child: _projects.isEmpty
                            ? EmptyState(
                                icon: Icons.folder_outlined,
                                message: 'projects_no_data'.tr,
                                description: 'projects_no_data_desc'.tr,
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                  childAspectRatio: 0.85,
                                ),
                                itemCount: _projects.length,
                                itemBuilder: (context, index) {
                                  return AnimatedListItem(
                                    index: index,
                                    animation: _animationController,
                                    maxAnimatedItems: 6,
                                    child: ProjectGridItem(
                                      project: _projects[index],
                                    ),
                                  );
                                },
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
