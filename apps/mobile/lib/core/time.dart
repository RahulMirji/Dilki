import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The wall clock, injectable so countdown logic can be tested.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// A countdown as the frames show it: "04:59", "00:42" (minutes and seconds, rounded up).
String formatCountdown(Duration left) {
  final secs = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  final m = secs ~/ 60;
  final s = secs % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
