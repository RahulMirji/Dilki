import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/auth/otp/otp_args.dart';
import 'package:dilki_mobile/features/auth/phone/sign_in_country.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// Why the last send did not go through.
sealed class PhoneSendError {
  const PhoneSendError();
}

class SendRateLimited extends PhoneSendError {
  const SendRateLimited(this.until);

  final DateTime until;
}

class SendFailed extends PhoneSendError {
  const SendFailed({this.failure});
  final AppFailure? failure;
}

class NumberBlocked extends PhoneSendError {
  const NumberBlocked();
}

/// 02's form. The number is always Indian ([SignInCountry]).
class PhoneFormState {
  const PhoneFormState({this.digits = '', this.showInvalid = false, this.error, this.sending = false});

  /// National number digits as typed (no spaces).
  final String digits;

  /// Shown after invalid submission or blur, or when the server rejects the number.
  final bool showInvalid;
  final PhoneSendError? error;
  final bool sending;

  PhoneNumber? get _number =>
      digits.isEmpty ? null : PhoneNumber.parse(digits, destinationCountry: SignInCountry.isoCode);

  bool get isValid => _number?.isValid(type: PhoneNumberType.mobile) ?? false;

  /// `+919876543210`.
  String? get e164 => isValid ? '+${_number!.countryCode}${_number!.nsn}' : null;

  /// `+91 98765 43210`, as 03 shows it.
  String? get display => isValid ? '+${_number!.countryCode} ${_number!.format(format: PhoneNumberFormat.nsn)}' : null;

  PhoneFormState copyWith({String? digits, bool? showInvalid, PhoneSendError? Function()? error, bool? sending}) =>
      PhoneFormState(
        digits: digits ?? this.digits,
        showInvalid: showInvalid ?? this.showInvalid,
        error: error != null ? error() : this.error,
        sending: sending ?? this.sending,
      );
}

class PhoneController extends Notifier<PhoneFormState> {
  @override
  PhoneFormState build() => const PhoneFormState();

  DateTime get _now => ref.read(clockProvider)();

  void edit(String digits) {
    final error = state.error;
    state = state.copyWith(
      digits: digits,
      showInvalid: false,
      // Editing clears a blocked or failed send; a rate limit stays until it runs out.
      error: () => error is SendRateLimited && error.until.isAfter(_now) ? error : null,
    );
  }

  /// Called when the field loses focus.
  void blurred() {
    if (state.digits.isNotEmpty && !state.isValid) state = state.copyWith(showInvalid: true);
  }

  /// Clears a rate limit that has run out (called by the screen's ticker).
  void tick() {
    final error = state.error;
    if (error is SendRateLimited && !error.until.isAfter(_now)) state = state.copyWith(error: () => null);
  }

  bool canSend({required bool online}) {
    final error = state.error;
    final limited = error is SendRateLimited && error.until.isAfter(_now);
    return online && state.isValid && !state.sending && !limited && error is! NumberBlocked;
  }

  /// Sends the code. Returns the arguments for 03 on success, null otherwise.
  Future<OtpArgs?> send({required bool online}) async {
    if (state.sending) return null;
    if (!state.isValid) {
      state = state.copyWith(showInvalid: true);
      return null;
    }
    if (!canSend(online: online)) return null;
    final e164 = state.e164!;
    final display = state.display!;
    state = state.copyWith(sending: true, error: () => null);
    try {
      final sent = await ref.read(authRepositoryProvider).sendOtp(e164);
      state = state.copyWith(sending: false);
      return OtpArgs(e164: e164, display: display, resendAt: sent.resendDeadline(_now));
    } on ApiFailure catch (f) {
      switch (f.code) {
        case 'AUTH_OTP_RATE_LIMITED' || 'RATE_LIMITED' when f.retryAfter != null:
          state = state.copyWith(sending: false, error: () => SendRateLimited(_now.add(f.retryAfter!)));
        case 'AUTH_PHONE_BLOCKED':
          state = state.copyWith(sending: false, error: () => const NumberBlocked());
        case 'AUTH_PHONE_INVALID':
          state = state.copyWith(sending: false, showInvalid: true);
        default:
          state = state.copyWith(sending: false, error: () => SendFailed(failure: f));
      }
    } on CancelledFailure {
      if (ref.mounted) state = state.copyWith(sending: false);
    } on AppFailure catch (failure) {
      if (ref.mounted) state = state.copyWith(sending: false, error: () => SendFailed(failure: failure));
    }
    return null;
  }
}

final phoneControllerProvider = NotifierProvider.autoDispose<PhoneController, PhoneFormState>(PhoneController.new);
