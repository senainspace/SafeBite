import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../flow.dart';
import '../icons.dart';
import '../station.dart';
import '../theme.dart';
import '../widgets.dart';
import 'onboarding.dart';

/// Home / Profiles / Station with the bottom menu.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialTab = stationTab});

  static const homeTab = 0;
  static const profilesTab = 1;
  static const stationTab = 2;

  final int initialTab;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _tab = widget.initialTab;
  late StationStatus _lastStatus = station.status;
  StreamSubscription<void>? _itemSub;

  @override
  void initState() {
    super.initState();
    station.addListener(_onStation);
    // def1 = "1" -> Item detected (on any tab)
    _itemSub = station.onItemPlaced.listen((_) {
      if (mounted) ScanFlow.onItemPlaced(context);
    });
    if (!station.isConnected) station.connect();
  }

  void _onStation() {
    // Station screen: once connected, go to Home.
    if (station.status == StationStatus.connected &&
        _lastStatus != StationStatus.connected &&
        _tab == MainShell.stationTab) {
      setState(() => _tab = MainShell.homeTab);
    }
    _lastStatus = station.status;
  }

  @override
  void dispose() {
    station.removeListener(_onStation);
    _itemSub?.cancel();
    super.dispose();
  }

  void _go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([station, profiles]),
      builder: (context, _) {
        final nav = BottomNav(index: _tab, onTap: _go);
        return switch (_tab) {
          MainShell.homeTab => _HomeTab(nav: nav, go: _go),
          MainShell.profilesTab => _ProfilesTab(nav: nav, go: _go),
          _ => _StationTab(nav: nav, go: _go),
        };
      },
    );
  }
}

// ---------------------------------------------------------------- 5. Home
class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.nav, required this.go});
  final Widget nav;
  final ValueChanged<int> go;

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final p = profiles.active;
    final connected = station.isConnected;
    final top = MediaQuery.paddingOf(context).top;
    void takePhoto() {
      if (connected) {
        ScanFlow.capture(context);
      } else {
        go(MainShell.stationTab);
      }
    }

    Widget quick(String icon, Color color, String label, VoidCallback onTap) => Expanded(
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Column(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration:
                      BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
                  child: Center(child: AppIcon(icon)),
                ),
                const SizedBox(height: 6),
                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        );

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.page),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24, top + 12, 24, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hi, ${p.name}', style: AppText.subtitle),
                        Text(_greeting(),
                            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => go(MainShell.profilesTab),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                          color: AppColors.primary, shape: BoxShape.circle),
                      child: Center(
                        child: Text(
                          p.name.isNotEmpty ? p.name.characters.first.toUpperCase() : '?',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: Row(children: [
                quick('camera', AppColors.coral, 'Scan', takePhoto),
                const SizedBox(width: 8),
                quick('user', AppColors.orange, 'Profiles', () => go(MainShell.profilesTab)),
                const SizedBox(width: 8),
                quick('bluetooth', AppColors.teal, 'Station', () => go(MainShell.stationTab)),
              ]),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 92,
                              height: 92,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: CircularProgressIndicator(
                                      value: connected ? 0.5 : 0,
                                      strokeWidth: 8,
                                      color: AppColors.ringAccent,
                                      backgroundColor: const Color(0x40FFFFFF),
                                    ),
                                  ),
                                  Center(
                                    child: Text(connected ? 'Ready' : 'Offline',
                                        style: const TextStyle(
                                            color: Colors.white, fontSize: 14,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(connected ? 'Station connected' : 'Station not connected',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 16,
                                          fontWeight: FontWeight.w600, height: 1.4)),
                                  Text(
                                      connected
                                          ? 'Put an item on the plate'
                                          : 'Tap Station to connect',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 12, height: 1.4)),
                                  const SizedBox(height: 8),
                                  Text(p.dotSummary,
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 12,
                                          fontWeight: FontWeight.w600, height: 1.4)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 136,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                        ),
                        padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: withGaps(const [
                                    Text('How it works', style: AppText.section),
                                    ListRow(
                                      icon: 'leaf',
                                      iconColor: AppColors.teal,
                                      title: '1. Place the item',
                                      subtitle: 'The station detects it',
                                    ),
                                    ListRow(
                                      icon: 'camera',
                                      iconColor: AppColors.orange,
                                      title: '2. Take a photo',
                                      subtitle: 'Show the barcode clearly',
                                    ),
                                  ]),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            PrimaryButton(
                              label: connected ? 'Take photo' : 'Connect station',
                              onPressed: takePhoto,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            nav,
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- 11. Profiles
class _ProfilesTab extends StatelessWidget {
  const _ProfilesTab({required this.nav, required this.go});
  final Widget nav;
  final ValueChanged<int> go;

  Future<void> _confirmDelete(BuildContext context, String id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete $name?'),
        content: const Text('This profile will be removed from this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await profiles.delete(id);
  }

  @override
  Widget build(BuildContext context) {
    final active = profiles.active;
    return SheetScreen(
      title: 'Profiles',
      subtitle: 'Shared station: who is eating?',
      headerHeight: 130,
      onBack: () => go(MainShell.homeTab),
      sheetTopPadding: 28,
      bottomNav: nav,
      children: [
        for (final p in profiles.profiles)
          ListRow(
            icon: 'user',
            iconColor: p.id == active.id ? AppColors.primary : AppColors.orange,
            title: p.name,
            subtitle: p.summary,
            selected: p.id == active.id,
            trailing: RadioDot(selected: p.id == active.id),
            onTap: () => profiles.setActive(p.id),
            onLongPress: p.guest ? null : () => _confirmDelete(context, p.id, p.name),
          ),
        const Text('Long-press a profile to delete it.',
            textAlign: TextAlign.center, style: AppText.small),
      ],
      actions: [
        PrimaryButton(
          label: 'Add profile',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const AllergensScreen())),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 4. Station
class _StationTab extends StatelessWidget {
  const _StationTab({required this.nav, required this.go});
  final Widget nav;
  final ValueChanged<int> go;

  @override
  Widget build(BuildContext context) {
    final s = station.status;
    final (String headerText, String badge, String hint) = switch (s) {
      StationStatus.searching => ('Searching nearby...', 'Searching', 'Keep your phone near the station.'),
      StationStatus.connecting => ('Connecting...', 'Found', 'Keep your phone near the station.'),
      StationStatus.connected => ('Connected', 'Connected', 'You can put an item on the plate.'),
      StationStatus.failed => ('Not connected', 'Not found', station.error ?? 'Try again.'),
      StationStatus.idle => ('Not connected', 'Offline', 'Tap Connect to search for the station.'),
    };

    return SheetScreen(
      title: 'Connect station',
      headerHeight: 345,
      onBack: () => go(MainShell.homeTab),
      sheetTopPadding: 28,
      bottomNav: nav,
      headerChild: Column(
        children: [
          _Radar(active: station.isBusy),
          const SizedBox(height: 14),
          Text(headerText,
              style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4)),
        ],
      ),
      children: [
        const Text('Available station', style: AppText.section),
        ListRow(
          icon: 'bluetooth',
          iconColor: AppColors.primary,
          title: 'SafeBite',
          subtitle: 'Raspberry Pi · Bluetooth LE',
          trailing: Pill(badge),
        ),
        Text(hint, style: AppText.small),
      ],
      actions: [
        if (s == StationStatus.connected)
          PrimaryButton(
            label: 'Disconnect',
            secondary: true,
            onPressed: () => station.disconnect(),
          )
        else
          PrimaryButton(
            label: 'Connect',
            onPressed: station.isBusy ? null : () => station.connect(),
          ),
      ],
    );
  }
}

/// Concentric circles with the Bluetooth mark; pulses while searching.
class _Radar extends StatefulWidget {
  const _Radar({required this.active});
  final bool active;

  @override
  State<_Radar> createState() => _RadarState();
}

class _RadarState extends State<_Radar> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _Radar old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.active && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Container(
          width: 210,
          height: 210,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.fromRGBO(255, 255, 255, 0.10 + 0.06 * t),
          ),
          child: Center(
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.fromRGBO(255, 255, 255, 0.14 + 0.06 * t),
              ),
              child: Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration:
                      const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                  child: const Center(
                      child: AppIcon('bluetooth', color: AppColors.primary, size: 44)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
