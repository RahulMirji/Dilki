import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

/// The document types of `GET /legal/{type}`, as the API names them.
abstract final class LegalTypes {
  static const terms = 'terms';
  static const privacy = 'privacy';
  static const communityGuidelines = 'community_guidelines';
}

/// A legal document of `GET /legal/{type}` in one language (draft contract:
/// `tool/mock_api/modules/legal.md`). Every field is required.
class LegalDocument {
  const LegalDocument({
    required this.type,
    required this.title,
    required this.version,
    required this.effectiveDate,
    required this.blocks,
    this.locale,
  });

  factory LegalDocument.fromJson(Object? body) {
    final j = Json.of(body);
    final blocks = j.raw['blocks'];
    if (blocks is! List || blocks.isEmpty) throw const ContractFailure('"blocks" must be a non-empty list');
    return LegalDocument(
      type: j.str('type'),
      title: j.str('title'),
      version: j.str('version'),
      effectiveDate: _date(j.str('effective_date')),
      blocks: [for (final (i, b) in blocks.indexed) LegalBlock.fromJson(Json.of(b, '"blocks[$i]"'))],
      locale: j.raw['locale'] == null ? null : j.str('locale'),
    );
  }

  final String type;
  final String title;

  /// The version the user accepts (`POST /legal/accept`).
  final String version;

  /// The calendar day the version took effect (`YYYY-MM-DD`, no time zone).
  final DateTime effectiveDate;
  final List<LegalBlock> blocks;
  final String? locale;

  static final _dateFormat = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static DateTime _date(String s) {
    final m = _dateFormat.firstMatch(s);
    if (m == null) throw ContractFailure('"effective_date" must be YYYY-MM-DD, got "$s"');
    return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }
}

/// One block of a document's body. An unknown block type is a contract error: legal text must
/// never be shown with a part silently left out.
sealed class LegalBlock {
  const LegalBlock();

  factory LegalBlock.fromJson(Json j) => switch (j.str('type')) {
    'heading' => LegalHeading(j.str('text')),
    'paragraph' => LegalParagraph(j.str('text')),
    'list' => LegalList(_items(j)),
    final other => throw ContractFailure('unknown legal block type "$other"'),
  };

  static List<String> _items(Json j) {
    final items = j.strings('items');
    if (items.isEmpty) throw const ContractFailure('"items" of a list block must not be empty');
    return items;
  }
}

class LegalHeading extends LegalBlock {
  const LegalHeading(this.text);

  final String text;
}

class LegalParagraph extends LegalBlock {
  const LegalParagraph(this.text);

  final String text;
}

/// A bulleted list.
class LegalList extends LegalBlock {
  const LegalList(this.items);

  final List<String> items;
}
