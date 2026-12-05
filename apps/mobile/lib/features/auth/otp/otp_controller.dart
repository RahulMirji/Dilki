import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/auth/otp/otp_args.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Why the code cannot be used right now.
sealed class OtpProblem {
  const OtpProblem();
}

class OtpWrong extends OtpProblem {
  const OtpWrong();
}

class OtpExpired extends OtpProblem {
  const OtpExpired();
}

/// Too many wrong codes: the boxes are disabled until [until] (server `retry_after`).
class OtpLocked extends OtpProblem {
  const OtpLocked(this.until);

  final DateTime until;
}

/// Too many resends: the code can still be entered, Resend waits until [until].
class OtpResendLimited extends OtpProblem {
  const OtpResendLimited(this.until);

  final DateTime until;
}

/// Network or server error; nothing about the code itself.
class OtpRequestFailed extends OtpProblem {
  const OtpRequestFailed({this.failure});
  final AppFailure? failure;
}

class OtpFormState {
  const OtpFormState({
    this.digits = '',
    this.problem,
    this.verifying = false,
    required this.resendAt,
    this.resending = false,
    this.sentAgain = 0,
  });

  final String digits;
  final OtpProblem? problem;
  final bool verifying;
  final DateTime resendAt;
  final bool resending;

  /// Increments each time a resend succeeds (the screen shows the "Code sent again" toast).
  final int sentAgain;

  OtpFormState copyWith({
    String? digits,
    OtpProblem? Function()? problem,
    bool? verifying,
    DateTime? resendAt,
    bool? resending,
    int? sentAgain,
  }) => OtpFormState(
    digits: digits ?? this.digits,
    problem: problem != null ? problem() : this.problem,
    verifying: verifying ?? this.verifying,
    resendAt: resendAt ?? this.resendAt,
    resending: resending ?? this.resending,
    sentAgain: sentAgain ?? this.sentAgain,
  );
}

class OtpController extends Notifier<OtpFormState> {
  OtpController(this.args);

  final OtpArgs args;

  DateTime get _now => ref.read(clockProvider)();

  @override
  OtpFormState build() => OtpFormState(resendAt: args.resendAt);

  bool get locked {
    final p = state.problem;
    return p is OtpLocked && p.until.isAfter(_now);
  }

  void edit(String digits) {
    final p = state.problem;
    state = state.copyWith(
      digits: digits,
      // A new attempt clears "wrong" and request errors; expiry and limits stay until resolved.
      problem: () => p is OtpWrong || p is OtpRequestFailed ? null : p,
    );
  }

  /// Clears limits that have run out (called by the screen's ticker).
  void tick() {
    final p = state.problem;
    if ((p is OtpLocked && !p.until.isAfter(_now)) || (p is OtpResendLimited && !p.until.isAfter(_now))) {
      state = state.copyWith(problem: () => null);
    }
  }

  bool canVerify({required bool online, required int length}) {
    final p = state.problem;
    return online && state.digits.length == length && !state.verifying && p is! OtpWrong && p is! OtpExpired && !locked;
  }

  /// Verifies the code. Returns the session on success (tokens are saved), null otherwise.
  Future<SessionInfo?> verify({required bool online, required int length}) async {
    if (!canVerify(online: online, length: length)) return null;
    final before = state.problem;
    // Only "wrong" and request errors end with a new attempt; a resend limit stays (M-21).
    state = state.copyWith(
      verifying: true,
      problem: () => before is OtpWrong || before is OtpRequestFailed ? null : before,
    );
    try {
      final result = await ref.read(authRepositoryProvider).verifyOtp(args.e164, state.digits);
      await ref.read(secureStoreProvider).writeTokens(result.tokens);
      state = state.copyWith(verifying: false);
      return result.session;
    } on ApiFailure catch (f) {
      final OtpProblem problem = switch (f.code) {
        'AUTH_OTP_INVALID' => const OtpWrong(),
        'AUTH_OTP_EXPIRED' => const OtpExpired(),
        'AUTH_OTP_LOCKED' when f.retryAfter != null => OtpLocked(_now.add(f.retryAfter!)),
        'AUTH_OTP_RATE_LIMITED' || 'RATE_LIMITED' when f.retryAfter != null => OtpLocked(_now.add(f.retryAfter!)),
        _ => OtpRequestFailed(failure: f),
      };
      state = state.copyWith(
        verifying: false,
        problem: () => problem,
        digits: problem is OtpLocked ? '' : null,
        // An expired code can be replaced right away.
        resendAt: problem is OtpExpired ? _now : null,
      );
    } on CancelledFailure {
      if (ref.mounted) state = state.copyWith(verifying: false);
    } on AppFailure catch (failure) {
      if (ref.mounted) state = state.copyWith(verifying: false, problem: () => OtpRequestFailed(failure: failure));
    }
    return null;
  }

  Future<void> resend() async {
    if (state.resending || state.resendAt.isAfter(_now) || locked) return;
    state = state.copyWith(resending: true);
    try {
      final sent = await ref.read(authRepositoryProvider).sendOtp(args.e164);
      state = state.copyWith(
        resending: false,
        digits: '',
        problem: () => null,
        resendAt: sent.resendDeadline(_now),
        sentAgain: state.sentAgain + 1,
      );
    } on ApiFailure catch (f) {
      final problem = (f.code == 'AUTH_OTP_RATE_LIMITED' || f.code == 'RATE_LIMITED') && f.retryAfter != null
          ? OtpResendLimited(_now.add(f.retryAfter!))
          : OtpRequestFailed(failure: f);
      state = state.copyWith(resending: false, problem: () => problem);
    } on CancelledFailure {
      if (ref.mounted) state = state.copyWith(resending: false);
    } on AppFailure catch (failure) {
      if (ref.mounted) state = state.copyWith(resending: false, problem: () => OtpRequestFailed(failure: failure));
    }
  }
}

final otpControllerProvider = NotifierProvider.autoDispose.family<OtpController, OtpFormState, OtpArgs>(
  OtpController.new,
);
