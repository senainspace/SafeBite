import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Profiles live only on the phone (no login).
class ProfileStore extends ChangeNotifier {
  static const _kProfiles = 'profiles';
  static const _kActive = 'activeId';
  static const _kOnboarded = 'onboarded';

  SharedPreferences? _prefs;
  List<Profile> _profiles = [Profile.guestProfile()];
  String _activeId = 'guest';
  bool onboarded = false;

  List<Profile> get profiles => List.unmodifiable(_profiles);

  Profile get active =>
      _profiles.firstWhere((p) => p.id == _activeId, orElse: () => _profiles.last);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_kProfiles);
    final list = <Profile>[];
    if (raw != null) {
      try {
        for (final j in jsonDecode(raw) as List) {
          list.add(Profile.fromJson(j as Map<String, dynamic>));
        }
      } catch (_) {
        // corrupted data: start fresh
      }
    }
    _profiles = [...list.where((p) => p.id != 'guest'), Profile.guestProfile()];
    _activeId = _prefs!.getString(_kActive) ?? 'guest';
    onboarded = _prefs!.getBool(_kOnboarded) ?? false;
    notifyListeners();
  }

  Future<void> _save() async {
    final real = _profiles.where((p) => !p.guest).map((p) => p.toJson()).toList();
    await _prefs?.setString(_kProfiles, jsonEncode(real));
    await _prefs?.setString(_kActive, _activeId);
    await _prefs?.setBool(_kOnboarded, onboarded);
  }

  Future<void> add({
    required String name,
    required List<String> allergens,
    required String spice,
  }) async {
    final p = Profile(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      allergens: allergens,
      spice: spice,
    );
    _profiles = [..._profiles.where((p) => !p.guest), p, Profile.guestProfile()];
    _activeId = p.id;
    onboarded = true;
    notifyListeners();
    await _save();
  }

  Future<void> setActive(String id) async {
    _activeId = id;
    notifyListeners();
    await _save();
  }

  Future<void> continueAsGuest() async {
    _activeId = 'guest';
    onboarded = true;
    notifyListeners();
    await _save();
  }

  Future<void> delete(String id) async {
    if (id == 'guest') return;
    _profiles = _profiles.where((p) => p.id != id).toList();
    if (_activeId == id) _activeId = 'guest';
    notifyListeners();
    await _save();
  }
}
