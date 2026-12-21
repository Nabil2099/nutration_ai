import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/bootstrap.dart';

export 'app/bootstrap.dart' show Bootstrap;

const _forceDevicePreview = bool.fromEnvironment('DEVICE_PREVIEW');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    DevicePreview(
      enabled: _forceDevicePreview || (kIsWeb && !kReleaseMode),
      builder: (_) => const Bootstrap(),
    ),
  );
}
