import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Line icons from SafeBite_UI.html (24 x 24, stroke only).
const _paths = <String, String>{
  'back': '<path d="M15 5l-7 7 7 7"/>',
  'chevron': '<path d="M9 5l7 7-7 7"/>',
  'check': '<path d="M5 12l5 5 9-10"/>',
  'bluetooth': '<path d="M7 7l10 10-5 4V3l5 4L7 17"/>',
  'camera': '<path d="M4 8h3l2-3h6l2 3h3v11H4z"/><circle cx="12" cy="13" r="3.5"/>',
  'user': '<circle cx="12" cy="8" r="4"/><path d="M4 21c1-5 15-5 16 0"/>',
  'grid': '<rect x="4" y="4" width="6" height="6" rx="1.5"/><rect x="14" y="4" width="6" height="6" rx="1.5"/>'
      '<rect x="4" y="14" width="6" height="6" rx="1.5"/><rect x="14" y="14" width="6" height="6" rx="1.5"/>',
  'leaf': '<path d="M5 19C5 9 11 5 20 4c0 10-5 15-13 14M5 20l8-9"/>',
  'barcode': '<path d="M4 6v12M8 6v12M11 6v12M15 6v12M18 6v12M20 6v12"/>',
  'warning': '<path d="M12 4l9 16H3z"/><path d="M12 10v4M12 17v.5"/>',
  'flame': '<path d="M12 3c1 5 6 6 6 11a6 6 0 01-12 0c0-3 2-4 3-6 1 2 2 2 3 1z"/>',
  // allergens
  'milk': '<path d="M9 3h6v3l2 4v11H7V10l2-4z"/><path d="M9 6h6M7 14h10"/>',
  'gluten': '<path d="M12 22V8"/><path d="M12 9c-3 0-4-2-4-4 3 0 4 2 4 4zM12 9c3 0 4-2 4-4-3 0-4 2-4 4z'
      'M12 14c-3 0-5-2-5-4 3 0 5 2 5 4zM12 14c3 0 5-2 5-4-3 0-5 2-5 4zM12 19c-3 0-5-2-5-4 3 0 5 2 5 4z'
      'M12 19c3 0 5-2 5-4-3 0-5 2-5 4zM12 5V2"/>',
  'eggs': '<path d="M12 3c4 0 7 7 7 11a7 7 0 01-14 0c0-4 3-11 7-11z"/><path d="M9 13c0-2 1-4 2-5"/>',
  'nuts': '<path d="M5 10c0-6 14-6 14 0z"/><path d="M6 10c0 6 3 9 6 11 3-2 6-5 6-11M12 5.5V3"/>',
  'peanuts': '<path d="M14 3c4 0 6 4 4 7-1 2-3 2-4 4s0 4-2 6c-3 3-8 1-8-3 0-3 3-4 5-5s1-3 2-6c.5-2 1.5-3 3-3z"/>'
      '<path d="M14 7h.1M10 17h.1M8 15h.1M16 8h.1"/>',
  'soy': '<path d="M4 18C4 9 11 4 21 4c0 10-7 17-16 16z"/><circle cx="9" cy="15" r="1.7"/>'
      '<circle cx="12.5" cy="11.5" r="1.7"/><circle cx="16" cy="8.5" r="1.5"/>',
  'fish': '<path d="M3 12c3-6 11-7 14 0-3 7-11 6-14 0z"/><path d="M17 12l4-4v8z"/><path d="M7 11h.1"/>',
  'shellfish': '<path d="M18 6c-7-4-15 1-14 8 1 5 7 7 11 5l-2-4c-2 1-4 0-4-2s3-4 7-2z"/>'
      '<path d="M18 6l3-3M18 6l3 2M9 8l2 3M5.5 12l4 1M15 19l3 2M15 19l4-1"/>',
  'sesame': '<path d="M8 4c3 3 3 7 0 8-3-1-3-5 0-8zM16 7c3 3 3 7 0 8-3-1-3-5 0-8zM10 13c3 3 3 7 0 8-3-1-3-5 0-8z"/>',
  'celery': '<path d="M9 21c0-5 0-8-2-11M15 21c0-5 0-8 2-11M12 21V9"/>'
      '<path d="M7 10c-4 0-4-5 0-5 0-3 5-3 5 0 0-3 5-3 5 0 4 0 4 5 0 5-2 0-3-1-5-1s-3 1-5 1zM8 21h8"/>',
  'mustard': '<path d="M10 2h4v4l2 3v12H8V9l2-3z"/><path d="M8 13h8M10 6h4"/>',
  'lupin': '<path d="M4 20C8 12 14 6 20 4c-2 6-8 12-16 16z"/><circle cx="10" cy="14" r="1.5"/>'
      '<circle cx="14" cy="10" r="1.5"/>',
};

class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, this.color = Colors.white, this.size = 22, this.stroke = 2});

  final String name;
  final Color color;
  final double size;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final body = _paths[name] ?? _paths['leaf']!;
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
        'stroke="#000000" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round">'
        '$body</svg>';
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// Illustrated plate from the design, with its soft drop shadow.
class Plate extends StatelessWidget {
  const Plate({super.key, required this.size});
  final double size;

  static const _svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">'
      '<circle cx="64" cy="64" r="63" fill="#fff"/>'
      '<circle cx="64" cy="64" r="51" fill="#F1F7F4"/>'
      '<circle cx="46" cy="50" r="19" fill="#4C9F62"/>'
      '<circle cx="58" cy="40" r="11" fill="#7FBF5B"/>'
      '<circle cx="83" cy="52" r="15" fill="#F2A03D"/>'
      '<circle cx="76" cy="83" r="20" fill="#A9CF62"/>'
      '<circle cx="45" cy="80" r="14" fill="#E0605A"/>'
      '<circle cx="63" cy="64" r="10" fill="#F6E3A1"/>'
      '<path d="M36 62q12 8 20-4M72 70q12-6 20 6" stroke="#2F7D4A" stroke-width="4" '
      'fill="none" stroke-linecap="round"/></svg>';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x470D3C2C), blurRadius: 18, offset: Offset(0, 12)),
        ],
      ),
      child: SvgPicture.string(_svg, width: size, height: size),
    );
  }
}
