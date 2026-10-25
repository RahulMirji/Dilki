import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

/// The severity of a notice (`level`): the tag of 57.
sealed class StrikeLevel {
  const StrikeLevel();
}

/// `WARNING`: no penalty yet.
class StrikeWarning extends StrikeLevel {
  const StrikeWarning();
}

/// `STRIKE`: strike [number] of the [limit] that lead to a suspension.
class NumberedStrike extends StrikeLevel {
  const NumberedStrike(this.number, this.limit);

  final int number;
  final int limit;
}

/// `FINAL_WARNING`: the next strike suspends the account.
class FinalStrikeWarning extends StrikeLevel {
  const FinalStrikeWarning();
}

/// What was violated: the closed list of `violation` codes.
enum StrikeViolation { inappropriateContent, harassment, fraud, impersonation }

/// What the notice does to the account (`consequence.code`, with `days` where it lasts).
sealed class StrikeConsequence {
  const StrikeConsequence();
}

/// `NONE`.
class NoPenalty extends StrikeConsequence {
  const NoPenalty();
}

/// `SEARCH_REDUCED`: the profile ranks lower in search for [days].
class LessInSearch extends StrikeConsequence {
  const LessInSearch(this.days);

  final int days;
}

/// `VISIBILITY_REDUCED`: the profile is shown less everywhere for [days].
class LessVisible extends StrikeConsequence {
  const LessVisible(this.days);

  final int days;
}

/// `SUSPENSION_NEXT`: one more strike suspends the account.
class SuspensionNext extends StrikeConsequence {
  const SuspensionNext();
}

/// The notice the user has to acknowledge: the `strike` object of `GET /strikes/pending`
/// (draft contract in `tool/mock_api/modules/strikes.md`).
class PendingStrike {
  const PendingStrike({
    required this.id,
    required this.level,
    required this.violation,
    required this.callAt,
    required this.expiresAt,
    required this.consequence,
    this.thumbnailUrl,
  });

  /// Throws [ContractFailure] when a required field is missing or a code is unknown.
  factory PendingStrike.fromJson(Json j) {
    final id = j.str('id');
    if (id.isEmpty) throw const ContractFailure('"id" is empty');
    final thumbnail = j.strOrNull('thumbnail_url');
    return PendingStrike(
      id: id,
      level: _level(j),
      violation: _violation(j.str('violation')),
      callAt: _date(j, 'call_at'),
      expiresAt: _date(j, 'expires_at'),
      consequence: _consequence(j.obj('consequence')),
      thumbnailUrl: thumbnail == null || thumbnail.isEmpty ? null : thumbnail,
    );
  }

  final String id;
  final StrikeLevel level;
  final StrikeViolation violation;

  /// When the call with the violation took place.
  final DateTime callAt;

  /// When the strike stops counting.
  final DateTime expiresAt;
  final StrikeConsequence consequence;

  /// The flagged content, shown blurred; null when the case has none.
  final String? thumbnailUrl;

  static DateTime _date(Json j, String key) => j.dateTimeOrNull(key) ?? (throw ContractFailure('"$key" is required'));

  static StrikeLevel _level(Json j) => switch (j.str('level')) {
    'WARNING' => const StrikeWarning(),
    'STRIKE' => NumberedStrike(_positive(j, 'strike_number'), _positive(j, 'strike_limit')),
    'FINAL_WARNING' => const FinalStrikeWarning(),
    final other => throw ContractFailure('unknown strike level "$other"'),
  };

  static StrikeViolation _violation(String code) => switch (code) {
    'INAPPROPRIATE_CONTENT' => StrikeViolation.inappropriateContent,
    'HARASSMENT' => StrikeViolation.harassment,
    'FRAUD' => StrikeViolation.fraud,
    'IMPERSONATION' => StrikeViolation.impersonation,
    _ => throw ContractFailure('unknown violation "$code"'),
  };

  static StrikeConsequence _consequence(Json c) => switch (c.str('code')) {
    'NONE' => const NoPenalty(),
    'SEARCH_REDUCED' => LessInSearch(_positive(c, 'days')),
    'VISIBILITY_REDUCED' => LessVisible(_positive(c, 'days')),
    'SUSPENSION_NEXT' => const SuspensionNext(),
    final other => throw ContractFailure('unknown consequence "$other"'),
  };

  static int _positive(Json j, String key) {
    final v = j.integer(key);
    if (v < 1) throw ContractFailure('"$key" must be at least 1');
    return v;
  }
}
