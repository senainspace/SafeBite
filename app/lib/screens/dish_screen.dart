import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';

/// 13. Result: meal. YOLO stage, NOT wired into the flow yet: fake data only.
class DishScreen extends StatelessWidget {
  const DishScreen({super.key});

  Widget _tags(List<(String, bool)> items) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (t, bad) in items)
            Pill(t,
                color: bad ? AppColors.allergicSoft : AppColors.soft,
                foreground: bad ? AppColors.allergic : AppColors.primaryDark),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final p = profiles.active;
    return SheetScreen(
      title: 'Allergic',
      headerHeight: 170,
      headerColor: AppColors.allergic,
      onBack: () => Navigator.of(context).pop(),
      plateSize: 150,
      plateOverlap: 75,
      children: [
        const SheetTitle('Lentil soup', caption: 'Estimate · hidden ingredients are possible'),
        const StatusStrip(
          color: AppColors.allergic,
          foreground: Colors.white,
          items: [('Milk', 'Possible'), ('Nuts', 'Not seen'), ('Spice', 'High')],
        ),
        const Text('Seen in the photo', style: AppText.rowTitle),
        _tags(const [('Lentil', false), ('Parsley', false), ('Red pepper flakes', false)]),
        const Text('From the recipe', style: AppText.rowTitle),
        _tags(const [('Butter (milk)', true), ('Flour (gluten)', false), ('Onion', false)]),
        ListRow(
          icon: 'flame',
          iconColor: AppColors.red,
          title: 'Spice warning',
          subtitle: 'Above your ${p.spice} setting',
        ),
      ],
      actions: [
        PrimaryButton(label: 'Done', onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}
