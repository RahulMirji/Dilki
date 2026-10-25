import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The legal line under the CTA (`legal_below()`): Caption 12/400 Slate, centered, with the
/// two links in Blue 500 and underlined.
///
/// [template] is the localized sentence produced with [termsToken] and [privacyToken] in
/// place of the link texts, so the link positions follow the translation.
class LegalLine extends StatefulWidget {
  const LegalLine({
    super.key,
    required this.template,
    required this.termsLabel,
    required this.privacyLabel,
    required this.onTerms,
    required this.onPrivacy,
  });

  static const termsToken = '\u2063TERMS\u2063';
  static const privacyToken = '\u2063PRIVACY\u2063';

  final String template;
  final String termsLabel;
  final String privacyLabel;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  @override
  State<LegalLine> createState() => _LegalLineState();
}

class _LegalLineState extends State<LegalLine> {
  late final TapGestureRecognizer _terms = TapGestureRecognizer()..onTap = () => widget.onTerms();
  late final TapGestureRecognizer _privacy = TapGestureRecognizer()..onTap = () => widget.onPrivacy();

  static const _style = FStyle(size: 12, weight: FontWeight.w400, lineHeight: 18, color: AppColors.slate);

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final link = _style.textStyle(color: AppColors.blue, weight: FontWeight.w500, decoration: TextDecoration.underline);
    final spans = <InlineSpan>[];
    final pattern = RegExp('${LegalLine.termsToken}|${LegalLine.privacyToken}');
    var last = 0;
    for (final m in pattern.allMatches(widget.template)) {
      if (m.start > last) spans.add(TextSpan(text: widget.template.substring(last, m.start)));
      final isTerms = m.group(0) == LegalLine.termsToken;
      spans.add(
        TextSpan(
          text: isTerms ? widget.termsLabel : widget.privacyLabel,
          style: link,
          recognizer: isTerms ? _terms : _privacy,
        ),
      );
      last = m.end;
    }
    if (last < widget.template.length) spans.add(TextSpan(text: widget.template.substring(last)));
    return FText.rich(
      TextSpan(children: spans),
      style: _style,
      align: TextAlign.center,
    );
  }
}
