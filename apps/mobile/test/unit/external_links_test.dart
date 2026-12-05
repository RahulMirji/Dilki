import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('config links permit only HTTPS, mail and supported store schemes', () {
    for (final link in [
      'https://dilki.in/privacy',
      'mailto:support@dilki.in',
      'market://details?id=in.dilki.mobile',
      'itms-apps://apps.apple.com/in/app/example/id123',
    ]) {
      expect(isAllowedExternalLink(Uri.parse(link)), isTrue, reason: link);
    }
    for (final link in [
      'javascript:alert(1)',
      'file:///private/data',
      'intent://arbitrary-app',
      'http://dilki.in',
      'https://user:password@dilki.in',
      'market://arbitrary-app',
      'itms-apps://untrusted.test',
      'mailto:',
    ]) {
      expect(isAllowedExternalLink(Uri.parse(link)), isFalse, reason: link);
    }
  });
}
