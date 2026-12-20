import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import '../core/models.dart';

/// Runs a network time calibration and reports the outcome with a snack bar.
Future<void> runCalibration(
  BuildContext context,
  AppController controller,
) async {
  if (controller.syncing) return;
  final bool ok = await controller.calibrate();
  if (!context.mounted) return;
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  final String message = ok
      ? '已完成 ${controller.report?.source.label ?? '网络'} 校时'
      : (controller.syncError ?? '校时失败，请稍后重试。');
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
