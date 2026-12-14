import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';

/// 连不上服务器时的整页状态：像 404 一样单独占一屏，不混在正常数据里。
///
/// 两种情况分开显示：
/// - [ServerOfflineView.network]：手机本身没有网络（Wi-Fi、流量都断了）；
/// - [ServerOfflineView.server]：手机有网，但面板连不上。
///
/// 只在"没有可用数据"时使用；如果只是刷新失败但还有旧数据，继续显示旧数据。
class ServerOfflineView extends StatelessWidget {
  const ServerOfflineView.network({
    super.key,
    required this.onRetry,
    this.onSwitchServer,
  }) : _kind = _OfflineKind.network,
       message = '';

  const ServerOfflineView.server({
    super.key,
    required this.message,
    required this.onRetry,
    this.onSwitchServer,
  }) : _kind = _OfflineKind.server;

  final _OfflineKind _kind;
  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onSwitchServer;

  @override
  Widget build(BuildContext context) {
    final isNetwork = _kind == _OfflineKind.network;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(30),
              ),
              child: AppIcon(
                isNetwork ? AppIcons.wifiOff : AppIcons.cloudOff,
                size: 46,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              isNetwork ? '手机没有网络' : '连不上服务器',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isNetwork
                  ? '请检查 Wi-Fi 或移动数据，网络恢复后会自动重连'
                  : '请检查服务器地址、网络，或者面板是否在运行',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 26),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 34),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26F97316),
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: const Text(
                  '重试',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            if (onSwitchServer != null) ...[
              const SizedBox(height: 14),
              GestureDetector(
                onTap: onSwitchServer,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    '切换服务器',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _OfflineKind { network, server }
