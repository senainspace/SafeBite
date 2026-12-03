import 'dart:convert';

/// Allergens the user can pick, with the Open Food Facts tags they match
/// (the station sends tags without the "en:" prefix).
class Allergen {
  const Allergen(this.label, this.tags);
  final String label;
  final List<String> tags;
}

const allergenList = <Allergen>[
  Allergen('Milk', ['milk']),
  Allergen('Gluten', ['gluten']),
  Allergen('Eggs', ['eggs']),
  Allergen('Nuts', ['nuts']),
  Allergen('Peanuts', ['peanuts']),
  Allergen('Soy', ['soybeans']),
  Allergen('Fish', ['fish']),
  Allergen('Shellfish', ['crustaceans', 'molluscs']),
  Allergen('Sesame', ['sesame-seeds']),
  Allergen('Celery', ['celery']),
  Allergen('Mustard', ['mustard']),
  Allergen('Lupin', ['lupin']),
];

/// Tags the app understands. Anything else (e.g. "tr:susam") cannot be
/// checked against the profile, so the result becomes "Unverified".
const _extraKnownTags = {
  'sulphur-dioxide-and-sulphites': 'Sulphites',
  'crustaceans': 'Crustaceans',
  'molluscs': 'Molluscs',
};

bool isKnownTag(String tag) =>
    _extraKnownTags.containsKey(tag) || allergenList.any((a) => a.tags.contains(tag));

String tagLabel(String tag) {
  if (_extraKnownTags.containsKey(tag)) return _extraKnownTags[tag]!;
  for (final a in allergenList) {
    if (a.tags.contains(tag)) return a.label;
  }
  // Unknown or other-language tag: "tr:susam" -> "susam (tr)"
  final m = RegExp(r'^([a-z]{2}):(.+)$').firstMatch(tag);
  final raw = m != null ? '${m.group(2)} (${m.group(1)})' : tag;
  return raw.replaceAll('-', ' ');
}

String joinLabels(Iterable<String> labels) {
  final l = labels.toList();
  if (l.isEmpty) return '';
  if (l.length == 1) return l.first;
  return '${l.sublist(0, l.length - 1).join(', ')} and ${l.last}';
}

const spiceLevels = ['None', 'Mild', 'Hot'];

class Profile {
  Profile({
    required this.id,
    required this.name,
    required this.allergens,
    required this.spice,
    this.guest = false,
  });

  final String id;
  final String name;
  final List<String> allergens; // labels from allergenList
  final String spice; // one of spiceLevels
  final bool guest;

  static Profile guestProfile() =>
      Profile(id: 'guest', name: 'Guest', allergens: const [], spice: 'None', guest: true);

  Set<String> get tags => {
        for (final a in allergenList)
          if (allergens.contains(a.label)) ...a.tags,
      };

  String get allergenSummary =>
      allergens.isEmpty ? 'No allergens selected' : allergens.join(', ');

  String get spiceLabel => switch (spice) {
        'Mild' => 'Mild spice',
        'Hot' => 'Hot spice',
        _ => 'No spice',
      };

  /// "Milk, Nuts · Mild spice"
  String get summary => guest ? allergenSummary : '$allergenSummary · $spiceLabel';

  /// "Milk · Nuts · Mild spice"
  String get dotSummary =>
      guest ? allergenSummary : [...allergens, spiceLabel].join(' · ');

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'allergens': allergens,
        'spice': spice,
      };

  static Profile fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as String,
        name: j['name'] as String,
        allergens: (j['allergens'] as List).map((e) => e.toString()).toList(),
        spice: spiceLevels.contains(j['spice']) ? j['spice'] as String : 'None',
      );
}

/// Result JSON from the station (def3).
/// {"s":"ok","n":"Name","a":["milk"],"t":["nuts"],"c":"869..."}
class ScanResult {
  ScanResult({
    required this.status,
    this.name = '',
    this.allergens = const [],
    this.traces = const [],
    this.code,
  });

  /// ok, no_barcode, not_found, unverified, or app-side: timeout, send_failed
  final String status;
  final String name;
  final List<String> allergens;
  final List<String> traces;
  final String? code;

  static ScanResult parse(String raw) {
    try {
      final j = jsonDecode(raw);
      if (j is! Map<String, dynamic>) return ScanResult(status: 'unverified');
      List<String> list(Object? v) =>
          v is List ? v.map((e) => e.toString()).toList() : const <String>[];
      return ScanResult(
        status: (j['s'] ?? 'unverified').toString(),
        name: (j['n'] ?? '').toString(),
        allergens: list(j['a']),
        traces: list(j['t']),
        code: j['c']?.toString(),
      );
    } catch (_) {
      return ScanResult(status: 'unverified');
    }
  }
}

enum Verdict { allergic, noMatch, unverified }

class Evaluation {
  Evaluation({
    required this.verdict,
    required this.detail,
    required this.result,
    this.contains = const [],
    this.mayContain = const [],
    this.reason,
  });

  final Verdict verdict;
  final String detail;
  final ScanResult result;
  final List<String> contains; // labels from the user's list
  final List<String> mayContain; // labels from the user's list (traces)
  final String? reason; // why it is unverified
}

const _reasons = {
  'no_barcode': 'The barcode could not be read. Try again with the barcode flat and in focus.',
  'not_found': 'This product is not in the station database.',
  'unverified': 'Allergen data is missing or incomplete for this product.',
  'timeout': 'The station did not answer in time.',
  'send_failed': 'The photo could not be sent to the station.',
};

/// Safety rule: no barcode, no product or empty/unknown allergen data
/// => Unverified. Never "safe".
Evaluation evaluate(ScanResult r, Profile p) {
  if (r.status != 'ok' || r.allergens.isEmpty) {
    return Evaluation(
      verdict: Verdict.unverified,
      detail: 'Do not assume it is safe.',
      result: r,
      reason: _reasons[r.status] ?? _reasons['unverified'],
    );
  }

  final userTags = p.tags;
  final contains = <String>[];
  final mayContain = <String>[];
  for (final a in allergenList) {
    if (!p.allergens.contains(a.label)) continue;
    if (a.tags.any(r.allergens.contains)) {
      contains.add(a.label);
    } else if (a.tags.any(r.traces.contains)) {
      mayContain.add(a.label);
    }
  }

  if (contains.isNotEmpty || mayContain.isNotEmpty) {
    final parts = <String>[
      if (contains.isNotEmpty) 'Contains ${joinLabels(contains.map((e) => e.toLowerCase()))}.',
      if (mayContain.isNotEmpty)
        'May contain ${joinLabels(mayContain.map((e) => e.toLowerCase()))}.',
    ];
    return Evaluation(
      verdict: Verdict.allergic,
      detail: parts.join(' '),
      result: r,
      contains: contains,
      mayContain: mayContain,
    );
  }

  final unknown = [...r.allergens, ...r.traces].where((t) => !isKnownTag(t)).toList();
  if (unknown.isNotEmpty && userTags.isNotEmpty) {
    return Evaluation(
      verdict: Verdict.unverified,
      detail: 'Do not assume it is safe.',
      result: r,
      reason: 'Some allergen data could not be checked: '
          '${unknown.map(tagLabel).join(', ')}.',
    );
  }

  return Evaluation(
    verdict: Verdict.noMatch,
    detail: userTags.isEmpty
        ? 'No allergens are selected in this profile.'
        : 'None of your allergens are listed.',
    result: r,
  );
}
