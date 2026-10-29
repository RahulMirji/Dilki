import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/account/restore/data/account_api.dart';
import 'package:frndu_mobile/features/account/restore/data/account_deletion.dart';
import 'package:frndu_mobile/features/settings/data/deletion_repository.dart';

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
  const DeletionOtpFailed();
}

/// The step-up sheet: the code that was sent and how its entry went.
class DeletionOtp {
  const DeletionOtp({
    required this.code,
    required this.resendAt,
    this.problem,
    this.deleting = false,
    this.resending = false,
  });

  final DeletionCode code;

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
    DeletionCode? code,
    DateTime? resendAt,
    DeletionOtpProblem? Function()? problem,
    bool? deleting,
    bool? resending,
  }) => DeletionOtp(
    code: code ?? this.code,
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
    this.sendingCode = false,
    this.otp,
  });

  final AccountDeletion details;

  /// "I understand..." is ticked.
  final bool checked;

  /// `POST /account/delete` answered `ACCOUNT_PAYOUT_PENDING` although the details showed none.
  final bool payoutRefused;
  final bool sendingCode;

  /// The OTP sheet is open.
  final DeletionOtp? otp;

  /// A pending payout blocks deletion until it finishes.
  bool get payoutPending => details.pendingWithdrawals != null || payoutRefused;

  /// "Permanently Delete Account" is offered (connectivity is the screen's to add).
  bool get canDelete => checked && !payoutPending && !sendingCode;

  DeletionReady copyWith({bool? checked, bool? payoutRefused, bool? sendingCode, DeletionOtp? Function()? otp}) =>
      DeletionReady(
        details: details,
        checked: checked ?? this.checked,
        payoutRefused: payoutRefused ?? this.payoutRefused,
        sendingCode: sendingCode ?? this.sendingCode,
        otp: otp == null ? this.otp : otp(),
      );
}

/// The account is `DELETING`; it goes for good at [deleteAt].
class DeletionDone extends DeletionState {
  const DeletionDone(this.deleteAt);

  final DateTime deleteAt;
}

/// 42 Account Deletion: the details (`GET /account/deletion`), the confirmation, the step-up
/// code (`POST /account/delete/otp`) and `POST /account/delete`.
class DeletionController extends Notifier<DeletionState> {
  static const _otpInvalid = 'AUTH_OTP_INVALID';
  static const _otpExpired = 'AUTH_OTP_EXPIRED';
  static const _otpLocked = 'AUTH_OTP_LOCKED';
  static const _otpRateLimited = 'AUTH_OTP_RATE_LIMITED';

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
      final code = await ref.read(deletionRepositoryProvider).sendCode();
      final now = _ready;
      if (!ref.mounted || now == null) return null;
      state = now.copyWith(
        sendingCode: false,
        otp: () => DeletionOtp(code: code, resendAt: _now.add(code.resendAfter)),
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
      final code = await ref.read(deletionRepositoryProvider).sendCode();
      final now = _ready?.otp;
      if (!ref.mounted || now == null) return;
      _setOtp(DeletionOtp(code: code, resendAt: _now.add(code.resendAfter)));
    } on AppFailure catch (f) {
      final now = _ready?.otp;
      if (!ref.mounted || now == null) return;
      _setOtp(now.copyWith(resending: false, problem: () => _problemOf(f) ?? const DeletionOtpFailed()));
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
    state = r.copyWith(otp: () => null);
  }

  /// Schedules the deletion with [code]. True when the account is now `DELETING`.
  Future<bool> confirm(String code) async {
    final r = _ready;
    final otp = r?.otp;
    if (r == null || otp == null || otp.deleting || otp.lockedAt(_now) || code.length != otp.code.length) return false;
    _setOtp(otp.copyWith(deleting: true, problem: () => null));
    try {
      final scheduled = await ref.read(deletionRepositoryProvider).delete(code);
      if (!ref.mounted) return true;
      state = DeletionDone(scheduled.deleteAt);
      return true;
    } on AppFailure catch (f) {
      final now = _ready;
      if (!ref.mounted || now == null || now.otp == null) return false;
      if (f is ApiFailure && f.code == DeletionRepository.payoutPending) {
        // The sheet closes onto the page, which now shows why it cannot go on.
        state = now.copyWith(payoutRefused: true, otp: () => null);
        return false;
      }
      _setOtp(now.otp!.copyWith(deleting: false, problem: () => _problemOf(f) ?? const DeletionOtpFailed()));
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
      _now.add(retryAfter ?? _ready?.otp?.code.resendAfter ?? Duration.zero),
    ),
    _ => null,
  };
}

final deletionControllerProvider = NotifierProvider.autoDispose<DeletionController, DeletionState>(
  DeletionController.new,
);
