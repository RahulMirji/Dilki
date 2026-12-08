import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/account/restore/data/account_api.dart';
import 'package:dilki_mobile/features/account/restore/data/account_deletion.dart';
import 'package:dilki_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:dilki_mobile/features/settings/data/deletion_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Why the code in the OTP sheet was not taken.
sealed class DeletionOtpProblem {
  const DeletionOtpProblem();
}

class DeletionOtpWrong extends DeletionOtpProblem {
  const DeletionOtpWrong();
}

class DeletionOtpExpired extends DeletionOtpProblem {
  const DeletionOtpExpired();
}

/// Too many wrong codes (or codes asked for): no entry until [until].
class DeletionOtpLocked extends DeletionOtpProblem {
  const DeletionOtpLocked(this.until);

  final DateTime until;
}

/// The request failed for another reason (network, server); the code may be tried again.
class DeletionOtpFailed extends DeletionOtpProblem {
  const DeletionOtpFailed([this.failure]);

  final AppFailure? failure;
}

/// The step-up sheet: the code that was sent and how its entry went.
class DeletionOtp {
  const DeletionOtp({
    required this.challenge,
    required this.resendAt,
    this.problem,
    this.deleting = false,
    this.resending = false,
  });

  /// The shared step-up's challenge (`POST /auth/step-up/send`, purpose `ACCOUNT_DELETION`).
  final StepUpChallenge challenge;

  /// When "Resend code" is offered again.
  final DateTime resendAt;
  final DeletionOtpProblem? problem;
  final bool deleting;
  final bool resending;

  /// Entry is blocked until the lock ends.
  bool lockedAt(DateTime now) => switch (problem) {
    DeletionOtpLocked(:final until) => until.isAfter(now),
    _ => false,
  };

  DeletionOtp copyWith({
    StepUpChallenge? challenge,
    DateTime? resendAt,
    DeletionOtpProblem? Function()? problem,
    bool? deleting,
    bool? resending,
  }) => DeletionOtp(
    challenge: challenge ?? this.challenge,
    resendAt: resendAt ?? this.resendAt,
    problem: problem == null ? this.problem : problem(),
    deleting: deleting ?? this.deleting,
    resending: resending ?? this.resending,
  );
}

sealed class DeletionState {
  const DeletionState();
}

class DeletionLoading extends DeletionState {
  const DeletionLoading();
}

class DeletionFailed extends DeletionState {
  const DeletionFailed(this.failure);

  final AppFailure failure;
}

class DeletionReady extends DeletionState {
  const DeletionReady({
    required this.details,
    this.checked = false,
    this.payoutRefused = false,
    this.earningsRefused = false,
    this.sendingCode = false,
    this.otp,
  });

  final AccountDeletion details;

  /// "I understand..." is ticked.
  final bool checked;

  /// `POST /account/delete` answered `ACCOUNT_PAYOUT_PENDING` although the details showed none.
  final bool payoutRefused;
  final bool earningsRefused;
  final bool sendingCode;

  /// The OTP sheet is open.
  final DeletionOtp? otp;

  /// A pending payout blocks deletion until it finishes.
  bool get payoutPending => details.pendingWithdrawals != null || payoutRefused;
  bool get earningsPending => details.unpaidHostEarnings != null || earningsRefused;

  /// "Permanently Delete Account" is offered (connectivity is the screen's to add).
  bool get canDelete => checked && !payoutPending && !earningsPending && !sendingCode;

  DeletionReady copyWith({bool? checked, bool? payoutRefused, bool? earningsRefused, bool? sendingCode, DeletionOtp? Function()? otp}) =>
      DeletionReady(
        details: details,
        checked: checked ?? this.checked,
        payoutRefused: payoutRefused ?? this.payoutRefused,
        earningsRefused: earningsRefused ?? this.earningsRefused,
        sendingCode: sendingCode ?? this.sendingCode,
        otp: otp == null ? this.otp : otp(),
      );
}

/// The account is `DELETING`; it goes for good at [deleteAt].
class DeletionDone extends DeletionState {
  const DeletionDone(this.deleteAt);

  final DateTime deleteAt;
}

/// 42 Account Deletion: the details (`GET /account/deletion`), the confirmation, the shared
/// step-up of 34.1 (`POST /auth/step-up/send` and `/verify`, purpose `ACCOUNT_DELETION`) and
/// `POST /account/delete` with its token.
class DeletionController extends Notifier<DeletionState> {
  static const _otpInvalid = 'AUTH_OTP_INVALID';
  static const _otpExpired = 'AUTH_OTP_EXPIRED';
  static const _otpLocked = 'AUTH_OTP_LOCKED';
  static const _otpRateLimited = 'AUTH_OTP_RATE_LIMITED';

  /// The token of a code that passed while the delete call itself failed (network): Delete
  /// again sends it without asking for another code. Dropped with the challenge.
  String? _stepUpToken;

  StepUpApi get _stepUp => ref.read(stepUpApiProvider(StepUpPurpose.accountDeletion));

  @override
  DeletionState build() {
    unawaited(Future.microtask(load));
    return const DeletionLoading();
  }

  DeletionReady? get _ready => switch (state) {
    final DeletionReady r => r,
    _ => null,
  };

  DateTime get _now => ref.read(clockProvider)();

  Future<void> load() async {
    state = const DeletionLoading();
    try {
      final details = await ref.read(accountApiProvider).getDeletion();
      if (!ref.mounted) return;
      state = DeletionReady(details: details);
    } on AppFailure catch (f) {
      if (!ref.mounted) return;
      state = DeletionFailed(f);
    }
  }

  void setChecked(bool checked) {
    final r = _ready;
    if (r == null || r.otp != null) return;
    state = r.copyWith(checked: checked);
  }

  /// Sends the step-up code and opens the sheet. Returns the failure for the page to show, or
  /// null when the sheet opened (or nothing was asked).
  Future<AppFailure?> requestCode() async {
    final r = _ready;
    if (r == null || !r.canDelete || r.otp != null) return null;
    state = r.copyWith(sendingCode: true);
    try {
      final challenge = await _stepUp.send();
      final now = _ready;
      if (!ref.mounted || now == null) return null;
      _stepUpToken = null;
      state = now.copyWith(
        sendingCode: false,
        otp: () => DeletionOtp(challenge: challenge, resendAt: _now.add(challenge.resendAfter)),
      );
      return null;
    } on AppFailure catch (f) {
      final now = _ready;
      if (ref.mounted && now != null) state = now.copyWith(sendingCode: false);
      return f;
    }
  }

  /// "Resend code" in the sheet: a new code, the countdown again, the problem cleared.
  Future<void> resend() async {
    final otp = _ready?.otp;
    if (otp == null || otp.resending || otp.deleting || _now.isBefore(otp.resendAt)) return;
    _setOtp(otp.copyWith(resending: true));
    try {
      final challenge = await _stepUp.send();
      final now = _ready?.otp;
      if (!ref.mounted || now == null) return;
      _stepUpToken = null;
      _setOtp(DeletionOtp(challenge: challenge, resendAt: _now.add(challenge.resendAfter)));
    } on AppFailure catch (f) {
      final now = _ready?.otp;
      if (!ref.mounted || now == null) return;
      _setOtp(now.copyWith(resending: false, problem: () => _problemOf(f) ?? DeletionOtpFailed(f)));
    }
  }

  /// Typing again clears a wrong-code message (a lock stays until it ends).
  void editCode() {
    final otp = _ready?.otp;
    if (otp == null || otp.problem == null || otp.lockedAt(_now)) return;
    _setOtp(otp.copyWith(problem: () => null));
  }

  void closeOtp() {
    final r = _ready;
    if (r == null || r.otp == null || r.otp!.deleting) return;
    _stepUpToken = null;
    state = r.copyWith(otp: () => null);
  }

  /// Schedules the deletion with [code]. True when the account is now `DELETING`.
  Future<bool> confirm(String code) async {
    final r = _ready;
    final otp = r?.otp;
    if (r == null || otp == null || otp.deleting || otp.lockedAt(_now) || code.length != otp.challenge.codeLength) {
      return false;
    }
    _setOtp(otp.copyWith(deleting: true, problem: () => null));
    try {
      final token = _stepUpToken ??= await _stepUp.verify(otp.challenge.id, code);
      final scheduled = await ref.read(deletionRepositoryProvider).delete(stepUpToken: token);
      _stepUpToken = null;
      if (!ref.mounted) return true;
      state = DeletionDone(scheduled.deleteAt);
      return true;
    } on AppFailure catch (f) {
      final now = _ready;
      if (!ref.mounted || now == null || now.otp == null) return false;
      if (f is ApiFailure && f.code == DeletionRepository.earningsUnpaid) {
        _stepUpToken = null;
        state = now.copyWith(earningsRefused: true, otp: () => null);
        return false;
      }
      if (f is ApiFailure && f.code == DeletionRepository.payoutPending) {
        // The sheet closes onto the page, which now shows why it cannot go on.
        _stepUpToken = null;
        state = now.copyWith(payoutRefused: true, otp: () => null);
        return false;
      }
      if (f is ApiFailure && f.code == DeletionRepository.stepUpInvalid) {
        // The token ran out between the code and the delete: a new code is needed.
        _stepUpToken = null;
        _setOtp(now.otp!.copyWith(deleting: false, problem: () => const DeletionOtpExpired()));
        return false;
      }
      _setOtp(now.otp!.copyWith(deleting: false, problem: () => _problemOf(f) ?? DeletionOtpFailed(f)));
      return false;
    }
  }

  void _setOtp(DeletionOtp otp) {
    final r = _ready;
    if (r == null) return;
    state = r.copyWith(otp: () => otp);
  }

  DeletionOtpProblem? _problemOf(AppFailure f) => switch (f) {
    ApiFailure(code: _otpInvalid) => const DeletionOtpWrong(),
    ApiFailure(code: _otpExpired) => const DeletionOtpExpired(),
    ApiFailure(code: _otpLocked || _otpRateLimited, :final retryAfter) => DeletionOtpLocked(
      // Without a retry time the lock lasts the resend wait the server gave.
      _now.add(retryAfter ?? _ready?.otp?.challenge.resendAfter ?? Duration.zero),
    ),
    _ => null,
  };
}

final deletionControllerProvider = NotifierProvider.autoDispose<DeletionController, DeletionState>(
  DeletionController.new,
);
