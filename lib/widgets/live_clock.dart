import 'dart:async';

import 'package:flutter/material.dart';

/// Live clock, Myanmar Standard Time (Asia/Yangon, UTC+6:30).
///
/// The device clock is already Yangon time on the user's phone, but the
/// offset is applied explicitly from UTC so the time is correct even
/// when the device timezone is set differently.
///
/// [formatHms] is pure and unit-tested; [LiveClock] ticks every second.
/// Time is always shown in 12-hour format with AM/PM (e.g. 6:13:22 PM).
String formatHms(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  final period = dt.hour < 12 ? 'AM' : 'PM';
  var hour12 = dt.hour % 12;
  if (hour12 == 0) hour12 = 12;
  return '$hour12:${two(dt.minute)}:${two(dt.second)} $period';
}

/// Current time in Myanmar Standard Time.
DateTime myanmarNow() =>
    DateTime.now().toUtc().add(const Duration(hours: 6, minutes: 30));

/// A text clock that ticks every second, formatted 12-hour (h:mm:ss AM/PM).
///
/// Tests set [debugFrozenTime] so golden screenshots are deterministic;
/// the production app never sets it.
class LiveClock extends StatefulWidget {
  final TextStyle? style;
  final String? label;

  /// When non-null, the clock shows this time and never ticks.
  /// Test-only; leave null in production.
  static DateTime? debugFrozenTime;

  /// When non-null, [now] returns this instant instead of the real clock.
  /// Test-only; leave null in production. Set it alongside
  /// [debugFrozenTime] so golden screenshots are fully deterministic:
  /// the screens read "today" through [now], while the ticking clock
  /// only freezes through [debugFrozenTime].
  static DateTime? debugFrozenNow;

  /// "Today" for the screens: frozen in tests, real otherwise.
  static DateTime now() => debugFrozenNow ?? DateTime.now();

  const LiveClock({super.key, this.style, this.label});

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<LiveClock> {
  Timer? _timer;
  DateTime _now = LiveClock.debugFrozenTime ?? myanmarNow();

  @override
  void initState() {
    super.initState();
    if (LiveClock.debugFrozenTime != null) return; // frozen for tests
    // Align the first tick to the next whole second so the displayed
    // seconds change exactly on the second.
    final msToNextSecond = 1000 - DateTime.now().millisecond;
    _timer = Timer(Duration(milliseconds: msToNextSecond), () {
      if (!mounted) return;
      setState(() => _now = myanmarNow());
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _now = myanmarNow());
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = formatHms(_now);
    final text = widget.label == null ? time : '${widget.label} $time';
    return Text(
      text,
      style: widget.style,
      key: const ValueKey('live_clock_text'),
    );
  }
}
