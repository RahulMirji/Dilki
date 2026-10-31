import 'package:flutter/widgets.dart';

/// Maps the call frames' 390 x 844 coordinates onto the real screen ([size], from the view's
/// constraints) so the call screens follow the phone instead of the frame.
///
/// - x: things centred in the frame (x 195) are placed from [cx]; things right-anchored are placed
///   from the right edge.
/// - y: the frames have a 47 px status bar and a 34 px home indicator. Things near the top move
///   by [top] (the extra status bar height), things near the bottom (call controls, actions,
///   toasts) by [bottom] (`844 - y` stays the same above the home indicator), and the middle
///   group (photo, name, waveform, cards) by [middle], so it stays centred between them.
///
/// At 390 x 844 with the frames' insets all three shifts are 0.
@immutable
class CallFrame {
  const CallFrame._(this.size, this.top, this.bottom);

  factory CallFrame.of(BuildContext context, BoxConstraints constraints) {
    final insets = MediaQuery.paddingOf(context);
    final size = constraints.biggest;
    return CallFrame._(size, insets.top - 47, size.height - insets.bottom - (844 - 34));
  }

  final Size size;

  /// Shift of things anchored to the top of the frame.
  final double top;

  /// Shift of things anchored to the bottom of the frame.
  final double bottom;

  /// Shift of things centred vertically in the frame.
  double get middle => (top + bottom) / 2;

  /// The screen's horizontal centre (the frame's x 195).
  double get cx => size.width / 2;
}
