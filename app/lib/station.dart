import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

enum StationStatus { idle, searching, connecting, connected, failed }

class StationException implements Exception {
  StationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// BLE link to the Raspberry Pi station.
///
/// def1  Pi -> phone  notify  "1" item on plate, "0" empty
/// def2  phone -> Pi  write   "S<bytes>", then JPEG chunks
/// def3  Pi -> phone  notify  result JSON
class Station extends ChangeNotifier {
  static final serviceUuid = Guid('12345678-1234-5678-1234-56789abcdef0');
  static final presenceUuid = Guid('12345678-1234-5678-1234-56789abcdef1');
  static final photoUuid = Guid('12345678-1234-5678-1234-56789abcdef2');
  static final resultUuid = Guid('12345678-1234-5678-1234-56789abcdef3');
  static const deviceName = 'SafeBite';

  StationStatus status = StationStatus.idle;
  String? error;
  bool itemPresent = false;

  bool get isConnected => status == StationStatus.connected;
  bool get isBusy =>
      status == StationStatus.searching || status == StationStatus.connecting;

  BluetoothDevice? _device;
  BluetoothCharacteristic? _photo;
  final List<StreamSubscription> _subs = [];
  final _itemPlaced = StreamController<void>.broadcast();
  final _results = StreamController<String>.broadcast();

  /// Fires when def1 changes from "0" to "1".
  Stream<void> get onItemPlaced => _itemPlaced.stream;

  void _set(StationStatus s, [String? err]) {
    status = s;
    error = err;
    notifyListeners();
  }

  Future<void> connect() async {
    if (isBusy || isConnected) return;
    _set(StationStatus.searching);
    try {
      if (!await FlutterBluePlus.isSupported) {
        _set(StationStatus.failed, 'Bluetooth is not supported on this phone.');
        return;
      }
      final adapter = await FlutterBluePlus.adapterState
          .where((s) => s != BluetoothAdapterState.unknown)
          .first
          .timeout(const Duration(seconds: 5),
              onTimeout: () => BluetoothAdapterState.unknown);
      if (adapter != BluetoothAdapterState.on) {
        _set(StationStatus.failed, 'Turn on Bluetooth and try again.');
        return;
      }

      final device = await _scan();
      if (device == null) {
        _set(StationStatus.failed, 'Station not found. Is it switched on?');
        return;
      }

      _set(StationStatus.connecting);
      await device.connect(timeout: const Duration(seconds: 15), autoConnect: false);
      _device = device;

      final services = await device.discoverServices();
      final service = services.where((s) => s.uuid == serviceUuid).firstOrNull;
      if (service == null) throw StationException('SafeBite service not found.');
      BluetoothCharacteristic find(Guid id) {
        final c = service.characteristics.where((c) => c.uuid == id).firstOrNull;
        if (c == null) throw StationException('Station characteristic $id missing.');
        return c;
      }

      final presence = find(presenceUuid);
      final result = find(resultUuid);
      _photo = find(photoUuid);

      _subs.add(device.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected) _onDisconnected();
      }));
      _subs.add(presence.onValueReceived.listen(_onPresence));
      _subs.add(result.onValueReceived.listen((v) {
        _results.add(utf8.decode(v, allowMalformed: true));
      }));
      await presence.setNotifyValue(true);
      await result.setNotifyValue(true);

      _set(StationStatus.connected);
    } catch (e) {
      await _cleanup(disconnect: true);
      _set(StationStatus.failed, 'Could not connect: ${_short(e)}');
    }
  }

  Future<BluetoothDevice?> _scan() async {
    final found = Completer<BluetoothDevice?>();
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final adv = r.advertisementData;
        if (adv.serviceUuids.contains(serviceUuid) ||
            adv.advName == deviceName ||
            r.device.platformName == deviceName) {
          if (!found.isCompleted) found.complete(r.device);
        }
      }
    });
    try {
      // No service filter: some adverts carry only the name.
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 12));
      return await found.future
          .timeout(const Duration(seconds: 12), onTimeout: () => null);
    } finally {
      await sub.cancel();
      await FlutterBluePlus.stopScan();
    }
  }

  void _onPresence(List<int> v) {
    final now = v.isNotEmpty && v.first == 0x31; // "1"
    final rising = now && !itemPresent;
    itemPresent = now;
    notifyListeners();
    if (rising) _itemPlaced.add(null);
  }

  void _onDisconnected() {
    if (status != StationStatus.connected) return;
    _cleanup(disconnect: false);
    _set(StationStatus.failed, 'Station disconnected.');
  }

  Future<void> _cleanup({required bool disconnect}) async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    _photo = null;
    itemPresent = false;
    final d = _device;
    _device = null;
    if (disconnect && d != null) {
      try {
        await d.disconnect();
      } catch (_) {}
    }
  }

  Future<void> disconnect() async {
    await _cleanup(disconnect: true);
    _set(StationStatus.idle);
  }

  /// Sends the JPEG to def2 and waits for the result JSON on def3.
  Future<String> sendPhoto(
    Uint8List jpeg, {
    required void Function(double progress) onProgress,
    Duration resultTimeout = const Duration(seconds: 20),
  }) async {
    final photo = _photo;
    final device = _device;
    if (photo == null || device == null || !isConnected) {
      throw StationException('Station not connected.');
    }
    final chunk = max(20, min(180, device.mtuNow - 3));

    // Listen before sending so the answer cannot be missed.
    final answer = _results.stream.first;
    answer.ignore(); // avoid an unhandled error if sending fails first

    await photo.write(utf8.encode('S${jpeg.length}'), withoutResponse: false);
    for (var i = 0; i < jpeg.length; i += chunk) {
      if (!isConnected) throw StationException('Station disconnected.');
      final end = min(i + chunk, jpeg.length);
      await photo.write(jpeg.sublist(i, end), withoutResponse: false);
      onProgress(end / jpeg.length);
    }
    // Timeout counts only from the end of the transfer.
    return answer.timeout(resultTimeout);
  }

  static String _short(Object e) {
    final s = e.toString();
    return s.length > 120 ? '${s.substring(0, 120)}…' : s;
  }

  @override
  void dispose() {
    _cleanup(disconnect: true);
    _itemPlaced.close();
    _results.close();
    super.dispose();
  }
}
