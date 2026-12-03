import 'package:flutter/material.dart';

import '../app_state.dart';
import '../flow.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// 8-10. Allergic / No match / Unverified.
/// The word "Safe" is never shown as a result.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.evaluation});
  final Evaluation evaluation;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with FlowScreen {
  @override
  Widget build(BuildContext context) {
    final e = widget.evaluation;
    final r = e.result;
    final profile = profiles.active;
    final productName = r.name.isNotEmpty ? r.name : 'Unnamed product';
    final barcode = r.code != null ? 'Barcode ${r.code}' : null;
    void done() => Navigator.of(context).pop();

    switch (e.verdict) {
      case Verdict.allergic:
        return SheetScreen(
          title: 'Allergic',
          headerHeight: 170,
          headerColor: AppColors.allergic,
          onBack: done,
          plateSize: 140,
          plateOverlap: 70,
          children: [
            SheetTitle(productName, caption: barcode),
            StatusStrip(
              color: AppColors.allergic,
              foreground: Colors.white,
              items: [
                for (final a in e.contains) (a, 'Found'),
                for (final a in e.mayContain) (a, 'Trace'),
              ],
            ),
            ListRow(
              icon: 'warning',
              iconColor: AppColors.allergic,
              title: 'Not suitable for ${profile.name}',
              subtitle: e.detail,
            ),
            if (r.traces.isNotEmpty)
              ListRow(
                icon: 'warning',
                iconColor: AppColors.orange,
                title: 'May contain',
                subtitle: r.traces.map(tagLabel).join(', '),
              ),
            const ListRow(
              icon: 'barcode',
              iconColor: AppColors.primary,
              title: 'Product data',
              subtitle: 'Open Food Facts · offline',
            ),
          ],
          actions: [PrimaryButton(label: 'Done', onPressed: done)],
        );

      case Verdict.noMatch:
        return SheetScreen(
          title: 'No match found',
          headerHeight: 170,
          onBack: done,
          plateSize: 140,
          plateOverlap: 70,
          children: [
            SheetTitle(productName, caption: barcode),
            StatusStrip(
              color: AppColors.soft,
              foreground: AppColors.primaryDark,
              items: profile.allergens.isEmpty
                  ? [('Profile', 'No allergens selected')]
                  : [for (final a in profile.allergens) (a, 'Not listed')],
            ),
            ListRow(
              icon: 'check',
              iconColor: AppColors.primary,
              title: profile.allergens.isEmpty
                  ? 'No allergens in this profile'
                  : 'None of your allergens listed',
              subtitle: 'Listed allergens: ${r.allergens.map(tagLabel).join(', ')}'
                  '${r.traces.isNotEmpty ? '\nMay contain: ${r.traces.map(tagLabel).join(', ')}' : ''}',
            ),
            const ListRow(
              icon: 'warning',
              iconColor: AppColors.orange,
              title: 'Check the label',
              subtitle: 'Product data may be incomplete',
            ),
          ],
          actions: [PrimaryButton(label: 'Done', onPressed: done)],
        );

      case Verdict.unverified:
        final (reasonTitle, reasonIcon) = switch (r.status) {
          'no_barcode' => ('Barcode not readable', 'barcode'),
          'not_found' => ('Product not found', 'barcode'),
          'timeout' => ('No answer from station', 'bluetooth'),
          'send_failed' => ('Photo not sent', 'bluetooth'),
          'ok' => ('Allergen data unclear', 'warning'),
          _ => ('Allergen data missing', 'warning'),
        };
        return SheetScreen(
          title: 'Unverified',
          headerHeight: 170,
          headerGradient: AppGradients.unverified,
          onBack: done,
          plateSize: 140,
          plateOverlap: 70,
          children: [
            SheetTitle(
              r.name.isNotEmpty ? r.name : 'Could not check',
              caption: barcode != null
                  ? '$barcode · Do not assume it is safe'
                  : 'Do not assume it is safe',
            ),
            const StatusStrip(
              color: AppColors.unverifiedBar,
              foreground: AppColors.text,
              items: [('Status', 'Unverified')],
            ),
            ListRow(
              icon: reasonIcon,
              iconColor: AppColors.orange,
              title: reasonTitle,
              subtitle: e.reason,
            ),
            const ListRow(
              icon: 'warning',
              iconColor: AppColors.orange,
              title: 'Check the label',
              subtitle: 'Read the ingredients yourself',
            ),
          ],
          actions: [
            PrimaryButton(
              label: 'Try again',
              onPressed: station.isConnected
                  ? () => ScanFlow.capture(context, replace: true)
                  : null,
            ),
            PrimaryButton(label: 'Back', secondary: true, onPressed: done),
          ],
        );
    }
  }
}
