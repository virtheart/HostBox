import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 先把钥匙串里的服务器列表读出来，再决定第一屏是服务器页还是首页。
  try {
    await HostboxState.instance.boot();
  } catch (_) {
    // 读钥匙串失败（例如桌面端没解锁）也不能白屏，让用户重新添加服务器。
    HostboxState.instance.ready = true;
  }
  runApp(const HostboxApp());
}
