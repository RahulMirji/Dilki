import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:frndu_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

/// Money in the current locale, with the currency's own number of decimals (`$70.00`, `₹5,800.00`).
String formatPayoutMoney(Money money, String locale) {
  final format = NumberFormat.simpleCurrency(locale: locale, name: money.currency);
  final digits = format.decimalDigits ?? 2;
  return format.format(money.amountMinor / math.pow(10, digits));
}

/// "UPI ••• 1234" or "Bank ••• 4521" (the other types as 32 names them).
String payoutDestinationLabel(AppLocalizations l, PayoutDestination d) => switch (d.type) {
  PayoutMethodType.upi => l.withdrawDestUpi(d.maskedAccount),
  PayoutMethodType.bank => l.withdrawDestBank(d.maskedAccount),
  PayoutMethodType.paypal => l.withdrawDestOther(l.hostWalletTypePaypal, d.maskedAccount),
  PayoutMethodType.localWallet => l.withdrawDestOther(l.hostWalletTypeLocalWallet, d.maskedAccount),
};

/// Keeps digits only (at most [maxDigits]) and groups them as the locale does (`10,000`), with the
/// caret kept after the same number of digits.
class GroupedDigitsFormatter extends TextInputFormatter {
  GroupedDigitsFormatter(String locale, {this.maxDigits = 9}) : _format = NumberFormat.decimalPattern(locale);

  final NumberFormat _format;
  final int maxDigits;

  /// The amount in [text], null when it has no digits.
  static int? parse(String text) {
    final digits = text.replaceAll(RegExp('[^0-9]'), '');
    return digits.isEmpty ? null : int.parse(digits);
  }

  String format(int value) => _format.format(value);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp('[^0-9]'), '');
    if (digits.length > maxDigits) return oldValue;
    digits = digits.replaceFirst(RegExp('^0+(?=.)'), '');
    if (digits.isEmpty) return TextEditingValue.empty;
    final text = _format.format(int.parse(digits));
    final caret = newValue.selection.isValid ? newValue.selection.extentOffset : newValue.text.length;
    final digitsBefore = newValue.text
        .substring(0, caret.clamp(0, newValue.text.length))
        .replaceAll(RegExp('[^0-9]'), '')
        .length;
    var offset = text.length;
    var seen = 0;
    for (var i = 0; i < text.length; i++) {
      if (seen == digitsBefore) {
        offset = i;
        break;
      }
      if (RegExp('[0-9]').hasMatch(text[i])) seen++;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
