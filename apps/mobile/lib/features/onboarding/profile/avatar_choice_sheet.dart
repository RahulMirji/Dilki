import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

/// The personal-photo action returned by the pencil button's sheet.
sealed class AvatarSheetAction {
  const AvatarSheetAction();
}

class TakePhotoAction extends AvatarSheetAction {
  const TakePhotoAction();
}

class PickGalleryAction extends AvatarSheetAction {
  const PickGalleryAction();
}

class RetryPhotoAction extends AvatarSheetAction {
  const RetryPhotoAction();
}

class RemovePhotoAction extends AvatarSheetAction {
  const RemovePhotoAction();
}

/// Personal-photo actions only. Character avatars remain beside the profile picture.
Future<AvatarSheetAction?> showAvatarChoiceSheet(
  BuildContext context, {
  required bool hasAvatar,
  bool canRetry = false,
}) => showDilkiSheet<AvatarSheetAction>(
  context,
  builder: (context) => AvatarChoiceSheet(hasAvatar: hasAvatar, canRetry: canRetry),
);

class AvatarChoiceSheet extends StatelessWidget {
  const AvatarChoiceSheet({super.key, required this.hasAvatar, this.canRetry = false});

  final bool hasAvatar;
  final bool canRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: SingleChildScrollView(
        child: DilkiSheet(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: FText(l.profilePhotoSheetTitle, style: AppText.h3)),
                    IconButton(
                      tooltip: l.profileClose,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const LucideIcon(LucideGlyph.x, color: AppColors.navy, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final halfWidth = (constraints.maxWidth - 12) / 2;
                    // Fill both equal columns while retaining the existing compact height.
                    final height = math.max(
                      halfWidth * 0.72,
                      56 + 2 * MediaQuery.textScalerOf(context).scale(AppText.label.lineHeight),
                    );
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _PhotoActionTile(
                            height: height,
                            glyph: LucideGlyph.camera,
                            label: l.profileTakePhoto,
                            onTap: () => Navigator.of(context).pop(const TakePhotoAction()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _PhotoActionTile(
                            height: height,
                            glyph: LucideGlyph.image,
                            label: l.profileChoosePhoto,
                            onTap: () => Navigator.of(context).pop(const PickGalleryAction()),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                if (canRetry || hasAvatar) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (canRetry)
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(const RetryPhotoAction()),
                            child: FText(l.systemRetry, style: AppText.label, color: AppColors.blue),
                          ),
                        ),
                      if (hasAvatar)
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(const RemovePhotoAction()),
                            child: FText(l.profileRemovePhoto, style: AppText.label, color: AppColors.coral),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoActionTile extends StatelessWidget {
  const _PhotoActionTile({required this.height, required this.glyph, required this.label, required this.onTap});
  final double height;
  final LucideGlyph glyph;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(10)),
                  child: LucideIcon(glyph, color: AppColors.blue, size: 20),
                ),
                const SizedBox(height: 4),
                FText(label, style: AppText.label, color: AppColors.navy, align: TextAlign.center, maxLines: 2),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
