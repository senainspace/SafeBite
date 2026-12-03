import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../flow.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'result_screen.dart';

/// 7. Sending photo. Goes to the result automatically.
class SendingScreen extends StatefulWidget {
  const SendingScreen({super.key, required this.jpeg});
  final Uint8List jpeg;

  @override
  State<SendingScreen> createState() => _SendingScreenState();
}

enum _Stage { sending, reading, checking }

class _SendingScreenState extends State<SendingScreen> with FlowScreen {
  double _progress = 0;
  _Stage _stage = _Stage.sending;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    ScanResult result;
    try {
      final raw = await station.sendPhoto(
        widget.jpeg,
        onProgress: (p) {
          if (!mounted) return;
          setState(() {
            _progress = p;
            if (p >= 1) _stage = _Stage.reading;
          });
        },
      );
      result = ScanResult.parse(raw);
    } on TimeoutException {
      result = ScanResult(status: 'timeout');
    } catch (_) {
      result = ScanResult(status: 'send_failed');
    }
    if (!mounted) return;
    setState(() => _stage = _Stage.checking);
    final evaluation = evaluate(result, profiles.active);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ResultScreen(evaluation: evaluation)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_progress * 100).round();
    final header = switch (_stage) {
      _Stage.sending => '$pct% · Sending over Bluetooth',
      _Stage.reading => 'Reading barcode on the station',
      _Stage.checking => 'Checking allergens',
    };

    ListRow step(String title, bool done, bool current) => ListRow(
          icon: done ? 'check' : 'leaf',
          iconColor: done
              ? AppColors.primary
              : current
                  ? AppColors.orange
                  : AppColors.waiting,
          title: title,
          subtitle: done
              ? 'Completed'
              : current
                  ? 'In progress'
                  : 'Waiting',
        );

    return PopScope(
      canPop: false, // let the transfer finish
      child: SheetScreen(
        title: 'Checking',
        subtitle: header,
        headerHeight: 210,
        plateSize: 160,
        plateOverlap: 80,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _stage == _Stage.sending ? _progress : null,
              minHeight: 8,
              color: AppColors.primary,
              backgroundColor: AppColors.soft,
            ),
          ),
          step('Photo taken', true, false),
          step('Sending to station', _stage != _Stage.sending, _stage == _Stage.sending),
          step('Reading barcode', _stage == _Stage.checking, _stage == _Stage.reading),
          step('Checking allergens', false, _stage == _Stage.checking),
        ],
      ),
    );
  }
}
