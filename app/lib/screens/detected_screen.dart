import 'package:flutter/material.dart';

import '../flow.dart';
import '../icons.dart';
import '../theme.dart';
import '../widgets.dart';

/// 6. Item detected
class DetectedScreen extends StatefulWidget {
  const DetectedScreen({super.key});

  @override
  State<DetectedScreen> createState() => _DetectedScreenState();
}

class _DetectedScreenState extends State<DetectedScreen> with FlowScreen {
  void _camera() => ScanFlow.capture(context, replace: true);

  @override
  Widget build(BuildContext context) {
    return SheetScreen(
      title: 'Item detected',
      subtitle: 'Something is on the plate',
      headerHeight: 210,
      onBack: () => Navigator.of(context).pop(),
      plateSize: 180,
      plateOverlap: 76,
      children: [
        const Text('What is it?', textAlign: TextAlign.center, style: AppText.title),
        ListRow(
          icon: 'barcode',
          iconColor: AppColors.primary,
          title: 'Packaged product',
          subtitle: 'Show the barcode clearly',
          trailing: const AppIcon('chevron', color: AppColors.primary, size: 18),
          onTap: _camera,
        ),
        // Meal recognition (YOLO) is the next stage.
        const Opacity(
          opacity: 0.5,
          child: ListRow(
            icon: 'leaf',
            iconColor: AppColors.orange,
            title: 'Meal',
            subtitle: 'Coming soon',
          ),
        ),
      ],
      actions: [
        PrimaryButton(label: 'Open camera', onPressed: _camera),
      ],
    );
  }
}
