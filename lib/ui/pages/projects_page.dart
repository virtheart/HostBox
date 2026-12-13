import 'package:material_ui/material_ui.dart';

import '../widgets/placeholder_view.dart';

/// 项目：按项目分组管理主机、域名、部署流水线与环境变量。
class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(title: '项目', hint: '主机、域名、部署流水线都挂在项目下面');
  }
}
