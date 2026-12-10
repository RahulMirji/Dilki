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

/// An INR amount whose value is always integer paise. Typing keeps up to two decimal
/// places; a pasted fraction is never rounded or joined onto the whole rupee digits.
class RupeeAmountFormatter extends TextInputFormatter {
  static const defaultLocale = 'en_IN';
  RupeeAmountFormatter(String locale, {this.maxWholeDigits = 9}) : _format = NumberFormat.decimalPattern(locale);

  final NumberFormat _format;
  final int maxWholeDigits;

  static ({String whole, String fraction, bool decimal})? _parts(String text, NumberFormat format) {
    var value = text.trim();
    if (value.startsWith('₹')) {
      value = value.substring(1).trimLeft();
    } else if (value.toUpperCase().startsWith('INR')) {
      value = value.substring(3).trimLeft();
    }
    final zero = format.symbols.ZERO_DIGIT.runes.single;
    if (zero != 48) {
      value = String.fromCharCodes(
        value.runes.map((rune) => rune >= zero && rune <= zero + 9 ? rune - zero + 48 : rune),
      );
    }
    final separator = format.symbols.DECIMAL_SEP;
    final pieces = value.split(separator);
    if (pieces.length > 2) return null;
    final whole = pieces.first.replaceAll(format.symbols.GROUP_SEP, '');
    final fraction = pieces.length == 2 ? pieces.last : '';
    if (!RegExp(r'^[0-9]*$').hasMatch(whole) ||
        !RegExp(r'^[0-9]*$').hasMatch(fraction) ||
        fraction.length > 2 ||
        (whole.isEmpty && fraction.isEmpty && pieces.length == 1)) {
      return null;
    }
    return (whole: whole, fraction: fraction, decimal: pieces.length == 2);
  }

  static String _whole(String value) => value.isEmpty ? '0' : value.replaceFirst(RegExp(r'^0+(?=.)'), '');

  /// Reads a typed or grouped rupee amount exactly, without floating point conversion.
  static int? parse(String text, {String locale = defaultLocale, int maxWholeDigits = 9}) {
    final parts = _parts(text, NumberFormat.decimalPattern(locale));
    if (parts == null) return null;
    final whole = _whole(parts.whole);
    if (whole.length > maxWholeDigits) return null;
    return int.parse(whole) * 100 + int.parse(parts.fraction.padRight(2, '0'));
  }

  /// Max and recovered attempts use both decimal places, including a zero paise balance.
  String format(int paise) {
    if (paise < 0) throw ArgumentError.value(paise, 'paise');
    return '${_format.format(paise ~/ 100)}${_format.symbols.DECIMAL_SEP}${(paise % 100).toString().padLeft(2, '0')}';
  }

  int _digitsBefore(String text) {
    final zero = _format.symbols.ZERO_DIGIT.runes.single;
    return text.runes.where((rune) => (rune >= 48 && rune <= 57) || (rune >= zero && rune <= zero + 9)).length;
  }

  int _offsetAfterDigits(String text, int count) {
    if (count <= 0) return 0;
    for (var offset = 1; offset <= text.length; offset++) {
      if (_digitsBefore(text.substring(0, offset)) == count) return offset;
    }
    return text.length;
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (!newValue.composing.isCollapsed) return newValue;
    if (newValue.text.trim().isEmpty) return TextEditingValue.empty;
    final parts = _parts(newValue.text, _format);
    if (parts == null) return oldValue;
    final whole = _whole(parts.whole);
    if (whole.length > maxWholeDigits) return oldValue;
    final grouped = _format.format(int.parse(whole));
    final separator = _format.symbols.DECIMAL_SEP;
    final text = parts.decimal ? '$grouped$separator${parts.fraction}' : grouped;
    final caret = newValue.selection.isValid ? newValue.selection.extentOffset : newValue.text.length;
    final before = newValue.text.substring(0, caret.clamp(0, newValue.text.length));
    final decimalAt = before.indexOf(separator);
    final offset = decimalAt >= 0
        ? grouped.length + separator.length + _digitsBefore(before.substring(decimalAt + separator.length))
        : _offsetAfterDigits(grouped, _digitsBefore(before) - (parts.whole.length - whole.length));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset.clamp(0, text.length)),
    );
  }
}
