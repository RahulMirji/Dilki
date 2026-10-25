import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/icon_box.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

enum PhotoSourceChoice { camera, gallery, remove }

/// Opens the photo sheet (06 Photo-Sheet). Resolves to the chosen row, or null when dismissed.
Future<PhotoSourceChoice?> showPhotoSourceSheet(
  BuildContext context, {
  required String title,
  required String cameraLabel,
  required String galleryLabel,
  required String removeLabel,
}) {
  return showFrnduSheet<PhotoSourceChoice>(
    context,
    builder: (context) => PhotoSourceSheet(
      title: title,
      cameraLabel: cameraLabel,
      galleryLabel: galleryLabel,
      removeLabel: removeLabel,
      onSelect: (choice) => Navigator.of(context).pop(choice),
    ),
  );
}

/// The photo sheet (`photo_sheet()`): the H3 title 24 px from the top, then rows of 56 from
/// 70 px: a 48 px icon box (Blue Tint and Blue, Coral Tint and Error for Remove) at x 24 and the
/// 15/500 label at x 88 on the row baseline 34; 24 px and the home inset below the last row.
class PhotoSourceSheet extends StatelessWidget {
  const PhotoSourceSheet({
    super.key,
    required this.title,
    required this.cameraLabel,
    required this.galleryLabel,
    required this.removeLabel,
    required this.onSelect,
  });

  final String title;
  final String cameraLabel;
  final String galleryLabel;
  final String removeLabel;
  final ValueChanged<PhotoSourceChoice> onSelect;

  static const double rowHeight = 56;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final rows = [
      (PhotoSourceChoice.camera, LucideGlyph.camera, cameraLabel, false),
      (PhotoSourceChoice.gallery, LucideGlyph.image, galleryLabel, false),
      (PhotoSourceChoice.remove, LucideGlyph.trash, removeLabel, true),
    ];
    return SizedBox(
      height: 70 + rows.length * rowHeight + 24 + bottom,
      child: FrnduSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FText(title, style: AppText.h3, maxLines: 1),
            ),
            const SizedBox(height: 16),
            for (final (choice, glyph, label, destructive) in rows)
              _PhotoRow(
                glyph: glyph,
                label: label,
                destructive: destructive,
                onTap: () => onSelect(choice),
              ),
          ],
        ),
      ),
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.glyph, required this.label, required this.destructive, required this.onTap});

  final LucideGlyph glyph;
  final String label;
  final bool destructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: PhotoSourceSheet.rowHeight,
          child: Stack(
            children: [
              Positioned(
                left: 24,
                top: 4,
                child: IconBox(
                  glyph,
                  background: destructive ? AppColors.coralTint : AppColors.blueTint,
                  color: destructive ? AppColors.error : AppColors.blue,
                ),
              ),
              Positioned(
                left: 88,
                right: 24,
                top: 0,
                child: BaselineBox(
                  baseline: 34,
                  style: AppText.bodyMedium,
                  child: FText(
                    label,
                    style: AppText.bodyMedium,
                    color: destructive ? AppColors.error : AppColors.navy,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
