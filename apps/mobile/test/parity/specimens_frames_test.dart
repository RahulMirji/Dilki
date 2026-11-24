@Tags(['parity'])
library;

import 'dart:io';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_drawing/path_drawing.dart';

import '../support/frame_harness.dart';

// 00 App Shell TopBar specimens (`gen_00` in _gen/screens_e.py): galleries of DilkiTopBar,
// TopBarButton and SheetTopBar in each variant. Test-only; the copy is the frames' sample text.
// The spec note under each bar ("T1 Standard · back only", 12/600 Tertiary at y 139) is
// annotation, not app UI: it is masked (`_note`).

void _noop() {}

const _note = Rect.fromLTWH(20, 124, 360, 22);

final _priya = MemoryImage(File('test/fixtures/hosts/priya_full.jpg').readAsBytesSync());

TopBarButton _back() => const TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: _noop, semanticLabel: 'Back');

Widget _page(DilkiTopBar bar) => DilkiBackground(
  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const SizedBox(height: 47), bar]),
);

Future<void> _expect(WidgetTester t, String frame, Widget w, {List<Rect> masks = const [_note]}) async {
  await pumpFrame(t, Scaffold(resizeToAvoidBottomInset: false, body: w));
  await expectParity(t, '00_App-Shell_TopBar-$frame', masks: masks);
}

/// `video_scene('girl')` of `_gen/lib2.py`: the photo 550 x 600 at x -80 (top aligned) over
/// Coral Tint, Navy from y 560, the Navy shades at the top (0-180) and bottom (380-602).
class _VideoScene extends StatelessWidget {
  const _VideoScene();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    clipBehavior: Clip.hardEdge,
    children: [
      const ColoredBox(color: AppColors.coralTint),
      const Positioned(left: 0, top: 560, right: 0, bottom: 0, child: ColoredBox(color: AppColors.navy)),
      Positioned(
        left: -80,
        top: 0,
        width: 550,
        height: 600,
        child: Image(image: _priya, fit: BoxFit.cover, alignment: Alignment.topCenter),
      ),
      Positioned(
        left: 0,
        top: 0,
        right: 0,
        height: 180,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.navy.withValues(alpha: 0.55), AppColors.navy.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        top: 380,
        right: 0,
        height: 222,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.navy.withValues(alpha: 0), AppColors.navy.withValues(alpha: 0.9), AppColors.navy],
              stops: const [0, 0.75, 1],
            ),
          ),
        ),
      ),
      const Positioned(left: 0, top: 600, right: 0, bottom: 0, child: ColoredBox(color: AppColors.navy)),
    ],
  );
}

/// The Ruler's overlay (annotation only): dashed hit boxes, the bar outline and the edge lines.
class _RulerPainter extends CustomPainter {
  const _RulerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint()..color = AppColors.white.withValues(alpha: 0.85));
    Paint stroke(Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = c;
    void dashed(Rect r, Color c, double dash) =>
        canvas.drawPath(dashPath(Path()..addRect(r), dashArray: CircularIntervalList<double>([dash, dash])), stroke(c));
    for (final x in [12.0, 330.0, 282.0]) {
      dashed(Rect.fromLTWH(x + 0.5, 51.5, 48, 48), AppColors.error, 3);
    }
    dashed(const Rect.fromLTWH(0.5, 47.5, 390, 56), AppColors.blue, 4);
    canvas.drawLine(const Offset(24.5, 40), const Offset(24.5, 120), stroke(AppColors.error));
    canvas.drawLine(const Offset(366.5, 40), const Offset(366.5, 120), stroke(AppColors.error));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RulerPainter oldDelegate) => false;
}

void main() {
  group('00 TopBar specimens', () {
    testWidgets('T1-No-Title', (t) => _expect(t, 'T1-No-Title', _page(DilkiTopBar(leading: _back()))));
    testWidgets(
      'T1-Title',
      (t) => _expect(t, 'T1-Title', _page(DilkiTopBar(leading: _back(), title: 'Notifications'))),
    );
    testWidgets(
      'T1-One-Action',
      (t) => _expect(
        t,
        'T1-One-Action',
        _page(
          DilkiTopBar(
            leading: _back(),
            title: 'Transaction history',
            trailing: const TopBarButton(glyph: LucideGlyph.mail, onTap: _noop, semanticLabel: 'Mail'),
          ),
        ),
      ),
    );
    testWidgets(
      'T1-Two-Actions',
      (t) => _expect(
        t,
        'T1-Two-Actions',
        _page(
          DilkiTopBar(
            leading: _back(),
            trailing: const TopBarButton(glyph: LucideGlyph.moreVertical, onTap: _noop, semanticLabel: 'More'),
            trailing2: const TopBarButton(
              glyph: LucideGlyph.heart,
              onTap: _noop,
              semanticLabel: 'Favorite',
              look: TopBarButtonLook.bare,
            ),
          ),
        ),
      ),
    );
    testWidgets(
      'T2-Tab-Root',
      (t) => _expect(
        t,
        'T2-Tab-Root',
        _page(
          const DilkiTopBar(
            largeTitle: 'Messages',
            trailing: TopBarButton(
              glyph: LucideGlyph.search,
              onTap: _noop,
              semanticLabel: 'Search',
              look: TopBarButtonLook.bare,
            ),
          ),
        ),
      ),
    );
    // T3 on the full-screen video (`video_scene()`), drawn here from the frame's sample photo.
    testWidgets(
      'T3-Media',
      (t) => _expect(
        t,
        'T3-Media',
        Stack(
          fit: StackFit.expand,
          children: [
            const _VideoScene(),
            const Positioned(
              left: 0,
              right: 0,
              top: 47,
              child: DilkiTopBar(
                leading: TopBarButton(
                  glyph: LucideGlyph.arrowLeft,
                  onTap: _noop,
                  semanticLabel: 'Back',
                  look: TopBarButtonLook.media,
                ),
                trailing: TopBarButton(
                  glyph: LucideGlyph.moreVertical,
                  onTap: _noop,
                  semanticLabel: 'More',
                  look: TopBarButtonLook.media,
                ),
                trailing2: TopBarButton(
                  glyph: LucideGlyph.heart,
                  onTap: _noop,
                  semanticLabel: 'Favorite',
                  look: TopBarButtonLook.media,
                ),
              ),
            ),
          ],
        ),
        masks: const [],
      ),
    );
    // T4: behind the scrim the frame draws 13 Home (another screen's content): masked down to
    // the sheet top (180). The spec note inside the sheet (y 240) is annotation: masked.
    testWidgets(
      'T4-Sheet',
      (t) => _expect(
        t,
        'T4-Sheet',
        Stack(
          fit: StackFit.expand,
          children: [
            const DilkiBackground(),
            ColoredBox(color: AppColors.scrim),
            const Positioned(
              left: 0,
              right: 0,
              top: 180,
              bottom: 0,
              child: DilkiSheet(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SheetTopBar(title: 'Sheet title', onClose: _noop, closeLabel: 'Close'),
                ),
              ),
            ),
          ],
        ),
        masks: const [Rect.fromLTWH(0, 0, 390, 180), Rect.fromLTWH(20, 236, 360, 22)],
      ),
    );
    // The Ruler composes T1 (title, two actions) with the measuring overlay drawn from shapes.
    // Its red and blue labels are annotation text: masked.
    testWidgets(
      'Ruler',
      (t) => _expect(
        t,
        'Ruler',
        Stack(
          fit: StackFit.expand,
          children: [
            _page(
              DilkiTopBar(
                leading: _back(),
                title: 'Title',
                trailing: const TopBarButton(glyph: LucideGlyph.moreVertical, onTap: _noop, semanticLabel: 'More'),
                trailing2: const TopBarButton(
                  glyph: LucideGlyph.heart,
                  onTap: _noop,
                  semanticLabel: 'Favorite',
                  look: TopBarButtonLook.bare,
                ),
              ),
            ),
            const CustomPaint(painter: _RulerPainter()),
          ],
        ),
        masks: const [
          Rect.fromLTWH(140, 32, 110, 14), // "bar 56 (y 47–103)"
          Rect.fromLTWH(12, 102, 150, 20), // "hit 48×48 from x 12", "x 24 · back icon left edge"
          Rect.fromLTWH(326, 102, 30, 12), // "378"
          Rect.fromLTWH(244, 120, 122, 30), // "x 366 · right icon edge", "slot 2 → 330"
        ],
      ),
    );
  });
}
