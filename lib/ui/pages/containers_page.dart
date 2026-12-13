import 'package:material_ui/material_ui.dart';

import '../widgets/placeholder_view.dart';

/// 容器：容器列表、镜像、端口映射和启停操作。
class ContainersPage extends StatelessWidget {
  const ContainersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(title: '容器', hint: '容器、镜像、端口、日志都在这一页');
  }
}
