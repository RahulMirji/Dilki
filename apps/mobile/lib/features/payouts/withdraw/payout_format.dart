import 'dart:math' as math;

import 'package:dilki_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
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
/// caret kept after the same number of digits. Diamonds are whole: a fraction in what was typed or
/// pasted ("5,000.00") is dropped, never read as more digits (500,000).
class GroupedDigitsFormatter extends TextInputFormatter {
  GroupedDigitsFormatter(String locale, {this.maxDigits = 9}) : _format = NumberFormat.decimalPattern(locale);

  final NumberFormat _format;
  final int maxDigits;

  /// The amount in [text] (this formatter's output: digits and group separators), null when it
  /// has no digits.
  static int? parse(String text) {
    final digits = text.replaceAll(RegExp('[^0-9]'), '');
    return digits.isEmpty ? null : int.parse(digits);
  }

  String format(int value) => _format.format(value);

  /// [value] without the fraction of the text this edit inserted. The old text is this
  /// formatter's output, so any decimal separator in [value] was just typed or pasted; only what
  /// follows it within the insertion goes ("5,0|00" with a "." typed keeps 5,000).
  TextEditingValue _withoutInsertedFraction(String old, TextEditingValue value) {
    final separator = _format.symbols.DECIMAL_SEP;
    final text = value.text;
    if (!text.contains(separator)) return value;
    var start = 0;
    while (start < old.length && start < text.length && old[start] == text[start]) {
      start++;
    }
    var end = text.length;
    var oldEnd = old.length;
    while (end > start && oldEnd > start && old[oldEnd - 1] == text[end - 1]) {
      end--;
      oldEnd--;
    }
    final cut = text.substring(start, end).indexOf(separator);
    if (cut < 0) return value;
    return TextEditingValue(
      text: text.substring(0, start + cut) + text.substring(end),
      selection: TextSelection.collapsed(offset: start + cut),
    );
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final value = _withoutInsertedFraction(oldValue.text, newValue);
    var digits = value.text.replaceAll(RegExp('[^0-9]'), '');
    if (digits.length > maxDigits) return oldValue;
    digits = digits.replaceFirst(RegExp('^0+(?=.)'), '');
    if (digits.isEmpty) return TextEditingValue.empty;
    final text = _format.format(int.parse(digits));
    final caret = value.selection.isValid ? value.selection.extentOffset : value.text.length;
    final digitsBefore = value.text
        .substring(0, caret.clamp(0, value.text.length))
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
