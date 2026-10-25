import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/auth/data/auth_repository.dart';
import 'package:frndu_mobile/features/auth/otp/otp_args.dart';
import 'package:frndu_mobile/features/auth/phone/countries.dart';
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
  const SendFailed();
}

class NumberBlocked extends PhoneSendError {
  const NumberBlocked();
}

class PhoneFormState {
  const PhoneFormState({this.country, this.digits = '', this.showInvalid = false, this.error, this.sending = false});

  final CountryOption? country;

  /// National number digits as typed (no spaces).
  final String digits;

  /// The number was left invalid (shown after the field loses focus, or when the server says so).
  final bool showInvalid;
  final PhoneSendError? error;
  final bool sending;

  PhoneNumber? get _number =>
      country == null || digits.isEmpty ? null : PhoneNumber.parse(digits, destinationCountry: country!.isoCode);

  bool get isValid => _number?.isValid(type: PhoneNumberType.mobile) ?? false;

  /// `+919876543210`.
  String? get e164 => isValid ? '+${_number!.countryCode}${_number!.nsn}' : null;

  /// `+91 98765 43210`, as 03 shows it.
  String? get display => isValid ? '+${_number!.countryCode} ${_number!.formatNsn()}' : null;

  PhoneFormState copyWith({
    CountryOption? country,
    String? digits,
    bool? showInvalid,
    PhoneSendError? Function()? error,
    bool? sending,
  }) => PhoneFormState(
    country: country ?? this.country,
    digits: digits ?? this.digits,
    showInvalid: showInvalid ?? this.showInvalid,
    error: error != null ? error() : this.error,
    sending: sending ?? this.sending,
  );
}

class PhoneController extends Notifier<PhoneFormState> {
  @override
  PhoneFormState build() => PhoneFormState(country: _initialCountry());

  /// The device region if the app knows it, else the server's default; none otherwise.
  CountryOption? _initialCountry() {
    final region = PlatformDispatcher.instance.locale.countryCode;
    return CountryCatalog.byIso(region) ?? CountryCatalog.byIso(ref.read(remoteConfigProvider).value?.defaultCountry);
  }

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

  void selectCountry(CountryOption country) {
    state = state.copyWith(country: country, showInvalid: false);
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
    if (!canSend(online: online)) return null;
    final e164 = state.e164!;
    final display = state.display!;
    state = state.copyWith(sending: true, error: () => null);
    try {
      final sent = await ref.read(authRepositoryProvider).sendOtp(e164);
      state = state.copyWith(sending: false);
      return OtpArgs(e164: e164, display: display, resendAt: _now.add(sent.resendAfter));
    } on ApiFailure catch (f) {
      switch (f.code) {
        case 'AUTH_OTP_RATE_LIMITED' when f.retryAfter != null:
          state = state.copyWith(sending: false, error: () => SendRateLimited(_now.add(f.retryAfter!)));
        case 'AUTH_PHONE_BLOCKED':
          state = state.copyWith(sending: false, error: () => const NumberBlocked());
        case 'AUTH_PHONE_INVALID':
          state = state.copyWith(sending: false, showInvalid: true);
        default:
          state = state.copyWith(sending: false, error: () => const SendFailed());
      }
    } on AppFailure {
      state = state.copyWith(sending: false, error: () => const SendFailed());
    }
    return null;
  }
}

final phoneControllerProvider = NotifierProvider.autoDispose<PhoneController, PhoneFormState>(PhoneController.new);
