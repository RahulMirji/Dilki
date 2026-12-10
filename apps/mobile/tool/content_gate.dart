// Content gate (docs/planning/ui_implementation_phases.md §5.4). Fails when lib/ contains:
//   1. a string literal with words passed as visible text (Text, FText, TextSpan text,
//      label, hintText, semanticLabel, semanticsLabel, message, tooltip, title);
//   2. a `??` fallback to a string literal (an invented value when data is missing);
//   3. a parameter whose default value is a string literal with words (the same, as a
//      default argument);
//   4. an import of test/ or tool/ code (fixtures and the mock API must never ship);
//   5. a raw Color(0x...) or Material Colors.* outside lib/core/theme (colors come from
//      AppColors, which tool/design/audit_tokens.mjs checks against the frames);
// and when the bundled assets hold anything but the fonts and the frame art:
//   6. pubspec.yaml bundles a folder other than assets/art/, or assets/art/ holds a file
//      that is not one of the ArtSpec images in lib/shared/art/art_assets.g.dart.
//      Approved verification-positioning examples and host-status assets are registered separately below.
// Files listed in tool/content_gate_allowlist.txt are skipped (each with a reason).
//
// Run from apps/mobile:  dart run tool/content_gate.dart
import 'dart:io';

import 'package:dilki_mobile/shared/art/brand_art.dart';
import 'package:dilki_mobile/shared/art/diamond_art.dart';
import 'package:dilki_mobile/shared/art/gender_art.dart';
import 'package:dilki_mobile/shared/art/host_dashboard_art.dart';
import 'package:dilki_mobile/shared/art/host_earnings_art.dart';
import 'package:dilki_mobile/shared/art/leaderboard_art.dart';
import 'package:dilki_mobile/shared/art/login_art.dart';
import 'package:dilki_mobile/shared/art/payment_result_art.dart';

final _visibleText = RegExp(
  r'''(?:\b(?:Text|FText|SelectableText)\(\s*|\bTextSpan\(\s*text:\s*|\b(?:label|hintText|labelText|semanticLabel|semanticsLabel|message|tooltip|title|helperText|errorText):\s*)(['"])((?:\\.|(?!\1).)*)\1''',
);
final _fallback = RegExp(r'''\?\?\s*(['"])((?:\\.|(?!\1).)*)\1''');
// `{this.name = 'Guest'`, `, String label = 'Hello'`: a default inside a parameter list.
final _defaultArg = RegExp(
  r'''[{(,]\s*(?:required\s+)?(?:this\.\w+|super\.\w+|(?:final\s+)?String\??\s+\w+)\s*=\s*(['"])((?:\\.|(?!\1).)*)\1''',
);
final _badImport = RegExp(r'''^\s*import\s+['"](?:[^'"]*/)?(?:test|tool)/''', multiLine: true);
final _rawColor = RegExp(r'\bColor\(\s*0x|\bColors\.(?!transparent\b)');
final _interpolation = RegExp(r'\$\{[^}]*\}|\$[A-Za-z_][A-Za-z0-9_]*');
final _word = RegExp(r'[A-Za-z\u0900-\u097F]{2,}');

void main() {
  final root = Directory('lib');
  if (!root.existsSync()) {
    stderr.writeln('run from apps/mobile');
    exit(2);
  }
  final allow = <String>{};
  final allowFile = File('tool/content_gate_allowlist.txt');
  if (allowFile.existsSync()) {
    for (final line in allowFile.readAsLinesSync()) {
      final path = line.split('#').first.trim();
      if (path.isNotEmpty) allow.add(path);
    }
  }

  final problems = <String>[];
  final files = root.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final path = file.path;
    if (path.endsWith('.g.dart') || path.startsWith('lib/l10n/') || allow.contains(path)) continue;
    final source = file.readAsStringSync();
    final lines = source.split('\n');
    int lineOf(int offset) => '\n'.allMatches(source.substring(0, offset)).length + 1;
    bool commented(int offset) {
      final line = lines[lineOf(offset) - 1];
      final col = offset - source.lastIndexOf('\n', offset - 1) - 1;
      final slash = line.indexOf('//');
      return slash >= 0 && slash < col;
    }

    for (final m in _visibleText.allMatches(source)) {
      if (commented(m.start)) continue;
      final literal = m.group(2)!.replaceAll(_interpolation, '');
      if (_word.hasMatch(literal)) {
        problems.add('$path:${lineOf(m.start)}: visible text literal "${m.group(2)}" (use the ARB files)');
      }
    }
    for (final m in _fallback.allMatches(source)) {
      if (commented(m.start)) continue;
      problems.add(
        '$path:${lineOf(m.start)}: fallback to a literal "${m.group(2)}" (missing data must not be replaced)',
      );
    }
    for (final m in _defaultArg.allMatches(source)) {
      if (commented(m.start) || !_word.hasMatch(m.group(2)!.replaceAll(_interpolation, ''))) continue;
      problems.add('$path:${lineOf(m.start)}: default argument "${m.group(2)}" (missing data must not be replaced)');
    }
    for (final m in _badImport.allMatches(source)) {
      problems.add('$path:${lineOf(m.start)}: imports test/ or tool/ code');
    }
    if (!path.startsWith('lib/core/theme/')) {
      for (final m in _rawColor.allMatches(source)) {
        if (commented(m.start)) continue;
        problems.add('$path:${lineOf(m.start)}: raw color (use AppColors)');
      }
    }
  }

  problems.addAll(_assetProblems());

  if (problems.isEmpty) {
    stdout.writeln('content gate: ${files.length} files and the bundled assets, no problems');
    return;
  }
  problems.forEach(stderr.writeln);
  stderr.writeln('content gate: ${problems.length} problem(s)');
  exit(1);
}

/// Rule 6: only the frame art is bundled as assets (fonts are declared one by one under
/// `fonts:`). Every file in assets/art/ and its 2.0x/3.0x/4.0x variants must be an image an
/// ArtSpec in lib/shared/art/art_assets.g.dart points to.
List<String> _assetProblems() {
  final problems = <String>[];
  final pubspec = File('pubspec.yaml').readAsLinesSync();
  final start = pubspec.indexWhere((l) => l.trimRight() == '  assets:');
  if (start >= 0) {
    for (final line in pubspec.skip(start + 1)) {
      final entry = RegExp(r'^\s+-\s+(.+?)\s*$').firstMatch(line);
      if (entry == null) break;
      if (!{'assets/art/', 'assets/avatars/', 'assets/verification/'}.contains(entry.group(1))) {
        problems.add(
          'pubspec.yaml: bundles ${entry.group(1)} (only registered art, avatars and verification examples may be bundled)',
        );
      }
    }
  }

  final registry = File('lib/shared/art/art_assets.g.dart');
  final known = registry.existsSync()
      ? RegExp(r"ArtSpec\('assets/art/([^']+)'").allMatches(registry.readAsStringSync()).map((m) => m.group(1)!).toSet()
      : <String>{};
  // Approved dashboard artwork is independent of the generated SVG-frame registry.
  known.add(HostDashboardArt.headphones.substring('assets/art/'.length));
  // Approved character portraits are shared by the gender hero and option cards.
  known.addAll([GenderArt.male, GenderArt.female].map((asset) => asset.substring('assets/art/'.length)));
  // Approved shared currency jewel, crystal cluster and bundle chest.
  known.addAll(DiamondArt.assets.map((asset) => asset.substring('assets/art/'.length)));
  known.add(LoginArt.hero.substring('assets/art/'.length));
  known.add(BrandArt.mark.substring('assets/art/'.length));
  known.addAll(HostEarningsArt.assets.map((asset) => asset.substring('assets/art/'.length)));
  known.addAll(LeaderboardArt.assets.map((asset) => asset.substring('assets/art/'.length)));
  known.addAll(PaymentResultArt.assets.map((asset) => asset.substring('assets/art/'.length)));
  final art = Directory('assets/art');
  if (art.existsSync()) {
    for (final f in art.listSync(recursive: true).whereType<File>()) {
      final rel = f.path.substring('assets/art/'.length);
      final name = rel.replaceFirst(RegExp(r'^\d(?:\.\d)?x/'), '');
      if (name.startsWith('.')) continue; // .DS_Store and the like
      if (!known.contains(name)) problems.add('${f.path}: not an ArtSpec image in lib/shared/art/art_assets.g.dart');
    }
  }
  final avatars = Directory('assets/avatars');
  final expected = {
    for (final gender in ['male', 'female'])
      for (var n = 1; n <= 10; n++) 'v1-$gender-${n.toString().padLeft(2, '0')}.webp',
  };
  final actual = avatars.existsSync()
      ? avatars.listSync().whereType<File>().map((file) => file.uri.pathSegments.last).toSet()
      : <String>{};
  if (actual.difference(expected).isNotEmpty || expected.difference(actual).isNotEmpty) {
    problems.add('assets/avatars: expected exactly the 20 versioned character portraits');
  }
  final verification = Directory('assets/verification');
  const verificationExpected = {
    'position_correct.webp',
    'position_incorrect.webp',
    'host_verification_success.webp',
    'host_verification_retry.webp',
  };
  final verificationActual = verification.existsSync()
      ? verification
            .listSync(recursive: true)
            .whereType<File>()
            .map((file) => file.path.substring('assets/verification/'.length))
            .toSet()
      : <String>{};
  if (verificationActual.difference(verificationExpected).isNotEmpty ||
      verificationExpected.difference(verificationActual).isNotEmpty) {
    problems.add('assets/verification: expected exactly the approved positioning examples and host-status assets');
  }
  return problems;
}
