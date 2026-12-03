import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'screens/detected_screen.dart';
import 'screens/sending_screen.dart';

/// Scan flow: Item detected -> camera -> Sending photo -> Result.
/// Only one flow (and one camera) at a time.
class ScanFlow {
  static int _screens = 0;
  static bool _cameraOpen = false;

  static bool get active => _screens > 0 || _cameraOpen;

  static void screenOpened() => _screens++;
  static void screenClosed() => _screens--;

  /// def1 went to "1": show "Item detected" unless a flow is already running.
  static void onItemPlaced(BuildContext context) {
    if (active) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DetectedScreen()));
  }

  /// Opens the iOS camera, then the Sending screen.
  /// [replace]: replace the current flow screen instead of pushing on top.
  static Future<void> capture(BuildContext context, {bool replace = false}) async {
    if (_cameraOpen) return;
    if (!replace && active) return;
    _cameraOpen = true;
    XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        imageQuality: 60,
      );
    } on PlatformException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera not available: ${e.message ?? e.code}')),
        );
      }
    } finally {
      _cameraOpen = false;
    }
    if (file == null || !context.mounted) return;
    final bytes = await file.readAsBytes();
    if (!context.mounted) return;
    final route = MaterialPageRoute(builder: (_) => SendingScreen(jpeg: bytes));
    if (replace) {
      Navigator.of(context).pushReplacement(route);
    } else {
      Navigator.of(context).push(route);
    }
  }
}

/// Mixin for flow screens so [ScanFlow.active] knows one is on screen.
mixin FlowScreen<T extends StatefulWidget> on State<T> {
  @override
  void initState() {
    super.initState();
    ScanFlow.screenOpened();
  }

  @override
  void dispose() {
    ScanFlow.screenClosed();
    super.dispose();
  }
}
