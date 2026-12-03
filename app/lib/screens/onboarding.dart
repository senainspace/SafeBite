import 'package:flutter/material.dart';

import '../app_state.dart';
import '../icons.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'main_shell.dart';

/// 1. Welcome
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.page),
        padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: withGaps([
                    const Text('SafeBite',
                        style: TextStyle(
                            fontSize: 34, fontWeight: FontWeight.w700,
                            color: AppColors.primary, height: 1.4)),
                    const Plate(size: 230),
                    const Text('Eat with\nmore confidence',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 25, fontWeight: FontWeight.w700, height: 1.35)),
                    const Text('Check products against your allergens.',
                        textAlign: TextAlign.center, style: AppText.subtitle),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final w in [8.0, 8.0, 22.0]) ...[
                          Container(
                            width: w,
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: w > 8 ? AppColors.primary : AppColors.dots,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ], 22),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: withGaps([
                  PrimaryButton(
                    label: 'Create profile',
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const AllergensScreen())),
                  ),
                  PrimaryButton(
                    label: 'Continue as guest',
                    secondary: true,
                    onPressed: () async {
                      await profiles.continueAsGuest();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                            builder: (_) =>
                                const MainShell(initialTab: MainShell.stationTab)),
                        (_) => false,
                      );
                    },
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icon and pastel background for each allergen tile.
const _allergenStyle = <String, (String, Color)>{
  'Milk': ('milk', Color(0xFFDCEEFA)),
  'Gluten': ('gluten', Color(0xFFFBEBC0)),
  'Eggs': ('eggs', Color(0xFFFFF2C4)),
  'Nuts': ('nuts', Color(0xFFF0DCCB)),
  'Peanuts': ('peanuts', Color(0xFFF6E2C8)),
  'Soy': ('soy', Color(0xFFE3F1C8)),
  'Fish': ('fish', Color(0xFFD5EFED)),
  'Shellfish': ('shellfish', Color(0xFFFCDCD4)),
  'Sesame': ('sesame', Color(0xFFEFE9D2)),
  'Celery': ('celery', Color(0xFFD6EFDF)),
  'Mustard': ('mustard', Color(0xFFFFF0B3)),
  'Lupin': ('lupin', Color(0xFFE8DDF5)),
};

class _AllergenTile extends StatelessWidget {
  const _AllergenTile({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, bg) = _allergenStyle[label] ?? ('leaf', AppColors.soft);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
              color: selected ? AppColors.primary : AppColors.border, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 62,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration:
                        BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                    child: Center(
                        child: AppIcon(icon, color: AppColors.text, size: 23, stroke: 1.7)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  RadioDot(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 2. Step 1: name + allergens
class AllergensScreen extends StatefulWidget {
  const AllergensScreen({super.key});

  @override
  State<AllergensScreen> createState() => _AllergensScreenState();
}

class _AllergensScreenState extends State<AllergensScreen> {
  final _name = TextEditingController();
  final _selected = <String>{};

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _toggle(String label) => setState(() {
        if (!_selected.remove(label)) _selected.add(label);
      });

  @override
  Widget build(BuildContext context) {
    final canGo = _name.text.trim().isNotEmpty;
    final rows = <Widget>[];
    for (var i = 0; i < allergenList.length; i += 2) {
      rows.add(Row(children: [
        for (var j = i; j < i + 2; j++) ...[
          if (j > i) const SizedBox(width: 10),
          Expanded(
            child: j < allergenList.length
                ? _AllergenTile(
                    label: allergenList[j].label,
                    selected: _selected.contains(allergenList[j].label),
                    onTap: () => _toggle(allergenList[j].label),
                  )
                : const SizedBox(),
          ),
        ],
      ]));
    }

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SheetScreen(
        title: 'Your allergens',
        subtitle: 'Step 1 of 2 · Select all that apply',
        headerHeight: 130,
        onBack: () => Navigator.of(context).pop(),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(hintText: 'Your name'),
          ),
          Column(children: withGaps(rows, 10)),
        ],
        actions: [
          PrimaryButton(
            label: 'Continue',
            onPressed: canGo
                ? () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => SpiceScreen(
                        name: _name.text.trim(),
                        allergens: [
                          for (final a in allergenList)
                            if (_selected.contains(a.label)) a.label,
                        ],
                      ),
                    ))
                : null,
          ),
        ],
      ),
    );
  }
}

/// 3. Step 2: spice (only stored for now)
class SpiceScreen extends StatefulWidget {
  const SpiceScreen({super.key, required this.name, required this.allergens});
  final String name;
  final List<String> allergens;

  @override
  State<SpiceScreen> createState() => _SpiceScreenState();
}

class _SpiceScreenState extends State<SpiceScreen> {
  String _spice = 'Mild';

  static const _options = [
    ('None', 'No spicy food', AppColors.lime),
    ('Mild', 'A little spice is fine', AppColors.amber),
    ('Hot', 'I enjoy spicy food', AppColors.red),
  ];

  @override
  Widget build(BuildContext context) {
    return SheetScreen(
      title: 'Spice tolerance',
      headerHeight: 260,
      onBack: () => Navigator.of(context).pop(),
      headerChild: const Plate(size: 150),
      sheetTopPadding: 28,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How much spice is OK?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.4)),
            SizedBox(height: 12),
            Text('We warn you about spicy dishes.', style: AppText.subtitle),
          ],
        ),
        for (final (label, sub, color) in _options)
          ListRow(
            icon: 'flame',
            iconColor: color,
            title: label,
            subtitle: sub,
            selected: _spice == label,
            trailing: RadioDot(selected: _spice == label),
            onTap: () => setState(() => _spice = label),
          ),
      ],
      actions: [
        PrimaryButton(
          label: 'Start now',
          onPressed: () async {
            await profiles.add(name: widget.name, allergens: widget.allergens, spice: _spice);
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => MainShell(
                  initialTab:
                      station.isConnected ? MainShell.homeTab : MainShell.stationTab,
                ),
              ),
              (_) => false,
            );
          },
        ),
      ],
    );
  }
}
