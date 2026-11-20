import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

/// Renders a [PresetAvatarTheme] into PNG byte data for profile consumption.
Future<Uint8List> renderPresetAvatarBytes(PresetAvatarTheme avatar, {int size = 512}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()));

  final paint = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(0, 0),
      Offset(size.toDouble(), size.toDouble()),
      [avatar.gradientTop, avatar.gradientBottom],
    );
  canvas.drawCircle(Offset(size / 2, size / 2), size / 2, paint);

  final borderPaint = Paint()
    ..color = AppColors.white.withValues(alpha: 0.20)
    ..style = PaintingStyle.stroke
    ..strokeWidth = size * 0.03;
  canvas.drawCircle(Offset(size / 2, size / 2), size / 2 - borderPaint.strokeWidth / 2, borderPaint);

  final textPainter = TextPainter(
    text: TextSpan(
      text: avatar.emoji,
      style: TextStyle(fontSize: size * 0.52),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  textPainter.paint(
    canvas,
    Offset((size - textPainter.width) / 2, (size - textPainter.height) / 2),
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

/// The result returned when an avatar choice is made in [AvatarChoiceSheet].
sealed class AvatarSheetAction {
  const AvatarSheetAction();
}

class TakePhotoAction extends AvatarSheetAction {
  const TakePhotoAction();
}

class PickGalleryAction extends AvatarSheetAction {
  const PickGalleryAction();
}

class SelectPresetAction extends AvatarSheetAction {
  const SelectPresetAction(this.avatar);
  final PresetAvatarTheme avatar;
}

class RemovePhotoAction extends AvatarSheetAction {
  const RemovePhotoAction();
}

/// Opens the avatar choice sheet: Camera, Gallery, or 20 preset avatars.
Future<AvatarSheetAction?> showAvatarChoiceSheet(BuildContext context, {required bool hasAvatar}) {
  return showDilkiSheet<AvatarSheetAction>(
    context,
    builder: (context) => AvatarChoiceSheet(hasAvatar: hasAvatar),
  );
}

class AvatarChoiceSheet extends StatelessWidget {
  const AvatarChoiceSheet({super.key, required this.hasAvatar});

  final bool hasAvatar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final bottomInset = mq.padding.bottom;

    return SizedBox(
      height: 540 + bottomInset,
      child: DilkiSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 18),
            // Header: Title and Close button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Expanded(
                    child: FText(
                      l.profilePhotoSheetTitle,
                      style: AppText.h3,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: l.profileClose,
                    onTap: () => Navigator.of(context).pop(),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox.square(
                        dimension: 40,
                        child: Center(
                          child: LucideIcon(LucideGlyph.x, color: AppColors.navy, size: 20),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Actions: Take Photo & Gallery
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _SheetOptionButton(
                      glyph: LucideGlyph.camera,
                      label: l.profileTakePhoto,
                      onTap: () => Navigator.of(context).pop(const TakePhotoAction()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SheetOptionButton(
                      glyph: LucideGlyph.image,
                      label: l.profileChooseFromGallery,
                      onTap: () => Navigator.of(context).pop(const PickGalleryAction()),
                    ),
                  ),
                ],
              ),
            ),
            if (hasAvatar) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _SheetOptionButton(
                  glyph: LucideGlyph.delete,
                  label: l.profileRemovePhoto,
                  color: AppColors.coral,
                  onTap: () => Navigator.of(context).pop(const RemovePhotoAction()),
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Section Divider & Label
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Expanded(child: Container(height: 1, color: AppColors.border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: FText(
                      l.profileChooseAvatar,
                      style: AppText.label.copyWith(color: AppColors.slate),
                    ),
                  ),
                  Expanded(child: Container(height: 1, color: AppColors.border)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // 20 Preset Avatars Grid
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.only(bottom: bottomInset + 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: AvatarPalette.presets.length,
                  itemBuilder: (context, index) {
                    final preset = AvatarPalette.presets[index];
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(SelectPresetAction(preset)),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [preset.gradientTop, preset.gradientBottom],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.navy.withValues(alpha: 0.10),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                          border: Border.all(color: AppColors.white, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            preset.emoji,
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetOptionButton extends StatelessWidget {
  const _SheetOptionButton({
    required this.glyph,
    required this.label,
    required this.onTap,
    this.color = AppColors.navy,
  });

  final LucideGlyph glyph;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LucideIcon(glyph, color: color, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: FText(
                  label,
                  style: AppText.label.copyWith(color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
