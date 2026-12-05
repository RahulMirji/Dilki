import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The slot for the 11A tutorial video. There is no video plugin in the app yet; the player
/// lands behind this interface later (`docs/planning/ui_implementation_phases.md` §2: media surfaces are
/// slots). Until a player is registered in [tutorialVideoPlayerProvider], 11A hides the video
/// card and unlocks the terms with the static rule (scrolled to the end).
abstract interface class TutorialVideoPlayer {
  /// Plays [url] and emits the furthest watched fraction (0 to 1, position over duration) while
  /// it plays. The stream ends when the player closes. Seeking ahead must not count as watched.
  Stream<double> play(BuildContext context, Uri url);
}

/// Null: no player available (current state of the app).
final tutorialVideoPlayerProvider = Provider<TutorialVideoPlayer?>((ref) => null);
