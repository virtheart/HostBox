import 'package:material_ui/material_ui.dart';

import '../widgets/placeholder_view.dart';

/// 监控：CPU/内存/网络曲线、告警规则与历史事件。
class MonitorPage extends StatelessWidget {
  const MonitorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(title: '监控', hint: 'CPU、内存、网络的曲线和告警都在这里');
  }
}
