import 'package:flutter/material.dart';

import 'icons.dart';
import 'theme.dart';

List<Widget> withGaps(List<Widget> items, [double gap = 12]) {
  final out = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    if (i > 0) out.add(SizedBox(height: gap));
    out.add(items[i]);
  }
  return out;
}

/// Pill button: 54 px, uppercase. Primary = green gradient, secondary = light green.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          gradient: secondary ? null : AppGradients.primary,
          color: secondary ? AppColors.soft : null,
          boxShadow: secondary || !enabled
              ? null
              : const [
                  BoxShadow(color: Color(0x471F7A5C), blurRadius: 20, offset: Offset(0, 10)),
                ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(27),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Center(
              child: Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.56,
                  color: secondary ? AppColors.primaryDark : Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round 24 px selection mark.
class RadioDot extends StatelessWidget {
  const RadioDot({super.key, required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.primary : Colors.white,
        border: Border.all(
            color: selected ? AppColors.primary : AppColors.radioOff, width: 2),
      ),
      child: selected
          ? const Center(child: AppIcon('check', size: 14, stroke: 3))
          : null,
    );
  }
}

/// Coloured rounded square with a white icon.
class IconBox extends StatelessWidget {
  const IconBox({super.key, required this.icon, required this.color, this.size = 42});
  final String icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
      child: Center(child: AppIcon(icon, size: size * 0.52)),
    );
  }
}

/// White row: icon box, title + subtitle, optional trailing widget.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onLongPress,
  });

  final String icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              IconBox(icon: icon, color: iconColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.rowTitle),
                    if (subtitle != null) Text(subtitle!, style: AppText.small),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.soft, this.foreground = AppColors.primaryDark});
  final String text;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Text(text,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: foreground)),
    );
  }
}

/// Coloured strip with small label / bold value pairs (e.g. "Milk / Found").
class StatusStrip extends StatelessWidget {
  const StatusStrip({
    super.key,
    required this.items,
    required this.color,
    required this.foreground,
  });

  final List<(String, String)> items;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
      child: Wrap(
        alignment: WrapAlignment.spaceAround,
        runSpacing: 8,
        children: [
          for (final (label, value) in items)
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 84),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w500, height: 1.4,
                          color: foreground)),
                  Text(value,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700, height: 1.4,
                          color: foreground)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Bottom menu: icons, the active one also shows its label.
class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  static const _items = [('grid', 'Home'), ('user', 'Profiles'), ('bluetooth', 'Station')];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      height: 76 + bottom,
      padding: EdgeInsets.only(bottom: bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [BoxShadow(color: Color(0x1F1F7A5C), blurRadius: 24, offset: Offset(0, -8))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < _items.length; i++)
            Semantics(
              label: _items[i].$2,
              selected: i == index,
              button: true,
              child: Material(
                color: i == index ? AppColors.soft : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(_items[i].$1,
                            color: i == index ? AppColors.primaryDark : AppColors.secondary),
                        if (i == index) ...[
                          const SizedBox(width: 8),
                          Text(_items[i].$2,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark)),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CircleBackButton extends StatelessWidget {
  const CircleBackButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Back',
      button: true,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(side: BorderSide(color: Color(0x73FFFFFF))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Center(child: AppIcon('back')),
          ),
        ),
      ),
    );
  }
}

/// The design's main layout: coloured header, white sheet with 32 px rounded
/// top that overlaps the header, optional plate overlapping the sheet,
/// scrollable content and buttons pinned at the bottom.
class SheetScreen extends StatelessWidget {
  const SheetScreen({
    super.key,
    required this.title,
    required this.headerHeight,
    this.subtitle,
    this.onBack,
    this.headerColor,
    this.headerGradient = AppGradients.primary,
    this.headerChild,
    this.plateSize = 0,
    this.plateOverlap = 0,
    this.children = const [],
    this.actions = const [],
    this.bottomNav,
    this.sheetTopPadding = 24,
  });

  final String title;
  final String? subtitle;
  final double headerHeight; // without the status bar
  final VoidCallback? onBack;
  final Color? headerColor;
  final Gradient? headerGradient;
  final Widget? headerChild;
  final double plateSize;
  final double plateOverlap;
  final List<Widget> children;
  final List<Widget> actions;
  final Widget? bottomNav;
  final double sheetTopPadding;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = bottomNav == null ? MediaQuery.paddingOf(context).bottom : 0.0;
    final h = top + headerHeight;
    final contentTop = plateSize > 0 ? plateSize - plateOverlap + 12 : sheetTopPadding;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: h,
                  child: Container(
                    decoration: BoxDecoration(
                      color: headerColor,
                      gradient: headerColor == null ? headerGradient : null,
                    ),
                    padding: EdgeInsets.fromLTRB(24, top + 12, 24, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            if (onBack != null)
                              CircleBackButton(onTap: onBack!)
                            else
                              const SizedBox(width: 44, height: 44),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 19, fontWeight: FontWeight.w600,
                                      color: Colors.white)),
                            ),
                            const SizedBox(width: 12),
                            const SizedBox(width: 44),
                          ],
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 14),
                          Text(subtitle!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 13, height: 1.4, color: Colors.white)),
                        ],
                        if (headerChild != null) ...[
                          const SizedBox(height: 14),
                          headerChild!,
                        ],
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: h - 32,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(24, contentTop, 24, 24 + bottom),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: withGaps(children),
                                  ),
                                ),
                              ),
                              if (actions.isNotEmpty) const SizedBox(height: 12),
                              ...withGaps(actions),
                            ],
                          ),
                        ),
                        if (plateSize > 0)
                          Positioned(
                            top: -plateOverlap,
                            left: 0,
                            right: 0,
                            child: Center(child: Plate(size: plateSize)),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (bottomNav != null) bottomNav!,
        ],
      ),
    );
  }
}

/// Centered bold title under the plate (e.g. product name).
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key, this.caption});
  final String text;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(text, textAlign: TextAlign.center, style: AppText.title),
        if (caption != null) ...[
          const SizedBox(height: 4),
          Text(caption!, textAlign: TextAlign.center, style: AppText.small),
        ],
      ],
    );
  }
}
