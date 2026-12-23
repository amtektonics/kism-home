import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

Future<void> applyKioskChrome(bool enabled) async {
  if (kIsWeb) return;
  final binding = WidgetsBinding.instance;
  if (binding.runtimeType.toString().contains('Test')) return;
  try {
    if (enabled) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await WakelockPlus.enable();
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await WakelockPlus.disable();
    }
  } catch (_) {
    // Desktop platforms may not support every chrome API.
  }
}
