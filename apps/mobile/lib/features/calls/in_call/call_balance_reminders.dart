/// At most three reminders per call. A short call starts at its most urgent stage.
class CallBalanceReminders {
  final _shown = <int>{};

  int? next(int seconds) {
    if (seconds <= 0) return null;
    final stage = seconds <= 60
        ? 60
        : seconds <= 180
        ? 180
        : seconds <= 300
        ? 300
        : null;
    if (stage == null || _shown.contains(stage)) return null;
    _shown.addAll([300, 180, 60].where((threshold) => threshold >= stage));
    return stage;
  }
}
