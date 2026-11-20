import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/onboarding/permissions/permissions_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 12 Permissions Primer, drawn from its inputs (see `PermissionsPrimerScreen` for the
/// wiring): a full-height sheet 12 px under the status bar over the dimmed background, no back.
class PermissionsView extends StatelessWidget {
  const PermissionsView({
    super.key,
    required this.sending,
    required this.message,
    required this.onGrant,
    required this.onNotNow,
  });

  /// The answers are being sent after this choice: its button shows the spinner.
  final PermissionsChoice? sending;

  /// Why the last report failed, shown as a toast over the buttons.
  final String? message;
  final VoidCallback onGrant;
  final VoidCallback onNotNow;

  /// Grant Permissions and Not now, 56 high each.
  static const double _actionsHeight = 56 + ActionArea.gap + 56;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final idle = sending == null;
    final actions = ActionArea(
      children: [
        DilkiButton(
          label: l.permissionsGrant,
          onPressed: idle ? onGrant : null,
          loading: sending == PermissionsChoice.grant,
          iconRight: idle ? LucideGlyph.arrowRight : null,
        ),
        DilkiButton(
          label: l.permissionsNotNow,
          kind: DilkiButtonKind.ghost,
          onPressed: idle ? onNotNow : null,
          loading: sending == PermissionsChoice.notNow,
        ),
      ],
    );
    // Camera, microphone, notifications: the order the system prompts come in.
    final rows = [
      (LucideGlyph.camera, AppColors.coralTint, AppColors.coral, l.permissionsCamera, l.permissionsCameraDescription),
      (
        LucideGlyph.mic,
        AppColors.blueTint,
        AppColors.blue,
        l.permissionsMicrophone,
        l.permissionsMicrophoneDescription,
      ),
      (
        LucideGlyph.bell,
        AppColors.creamSurface,
        AppColors.warning,
        l.permissionsNotifications,
        l.permissionsNotificationsDescription,
      ),
    ];

    return DilkiBackground(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The frame dims the background under the sheet (scrim 0.25 x 0.8).
          ColoredBox(color: AppColors.navy.withValues(alpha: 0.2)),
          Positioned(
            left: 0,
            right: 0,
            top: mq.padding.top + 12,
            bottom: 0,
            child: DilkiSheet(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // The content runs to the bottom of the sheet behind the actions and ends
                  // 24 px above them.
                  SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      24,
                      0,
                      24,
                      24 + _actionsHeight + ActionArea.bottomGap + mq.padding.bottom,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 24),
                        const HeroArt(ArtAssets.heroPermissions, height: 132),
                        FText(l.permissionsTitle, style: AppText.h2, align: TextAlign.center),
                        const SizedBox(height: 8),
                        Center(
                          child: ConstrainedBox(
                            // The frame wraps this 300 px block before "and"; with the real
                            // glyphs that first line is 297 px, so the box is 296.
                            constraints: const BoxConstraints(maxWidth: 296),
                            child: FText(l.permissionsDescription, style: AppText.body, align: TextAlign.center),
                          ),
                        ),
                        const SizedBox(height: 20),
                        for (final (i, (glyph, background, color, title, description)) in rows.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _PermissionRow(
                            glyph: glyph,
                            background: background,
                            color: color,
                            title: title,
                            description: description,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Positioned(left: 0, right: 0, bottom: 0, child: actions),
                ],
              ),
            ),
          ),
          if (message != null)
            Positioned(
              left: 24,
              right: 24,
              // Above the two buttons, as the 03 toast sits above its button.
              bottom: mq.padding.bottom + ActionArea.bottomGap + _actionsHeight + 24,
              child: DilkiToast(message: message!, glyph: LucideGlyph.alertCircle),
            ),
        ],
      ),
    );
  }
}

/// One permission of 12: a White card 72 high (radius 16, 1.5 px Card Border), a 48 px tint
/// circle with the 24 px icon at x 16, the 15/700 title on the baseline 30 and the Notice
/// description from y 36, both from x 80. The frame's description box is 244 wide; it ends
/// 16 px from the right edge here (246 on the 342 card) because the first camera line the frame
/// draws ("…see each other") is 244.75 px with the real glyphs.
class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.glyph,
    required this.background,
    required this.color,
    required this.title,
    required this.description,
  });

  final LucideGlyph glyph;
  final Color background;
  final Color color;
  final String title;
  final String description;

  static final _titleStyle = AppText.bodyMedium.copyWith(weight: FontWeight.w700);

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: CustomPaint(
        painter: const _RowPainter(),
        child: SizedBox(
          height: 72,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 16,
                top: 12,
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                  child: LucideIcon(glyph, color: color),
                ),
              ),
              Positioned(
                left: 80,
                right: 16,
                top: 30 - _titleStyle.baselineInLine,
                child: FText(title, style: _titleStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              Positioned(left: 80, right: 16, top: 36, child: FText(description, style: AppText.notice)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowPainter extends CustomPainter {
  const _RowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius((Offset.zero & size).deflate(0.75), const Radius.circular(16));
    canvas.drawRRect(rrect, Paint()..color = AppColors.white);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.cardBorder,
    );
  }

  @override
  bool shouldRepaint(_RowPainter oldDelegate) => false;
}

/// The dialog of 12 for a permission the system will not prompt for again (Dialog-Camera-Off,
/// Dialog-Microphone-Off, Dialog-Notifications-Off). Opened with `barrierDismissible: false`.
class PermissionOffDialog extends StatelessWidget {
  const PermissionOffDialog({
    super.key,
    required this.permission,
    required this.onOpenSettings,
    required this.onNotNow,
  });

  final AppPermission permission;
  final VoidCallback onOpenSettings;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (glyph, title, body) = switch (permission) {
      AppPermission.camera => (LucideGlyph.camera, l.permissionsCameraOffTitle, l.permissionsCameraOffBody),
      AppPermission.microphone => (LucideGlyph.mic, l.permissionsMicrophoneOffTitle, l.permissionsMicrophoneOffBody),
      AppPermission.notifications => (
        LucideGlyph.bell,
        l.permissionsNotificationsOffTitle,
        l.permissionsNotificationsOffBody,
      ),
    };
    return DilkiDialog(
      icon: glyph,
      title: title,
      body: body,
      actions: [
        DilkiButton(label: l.permissionsOpenSettings, onPressed: onOpenSettings),
        DilkiButton(label: l.permissionsNotNow, kind: DilkiButtonKind.ghost, onPressed: onNotNow),
      ],
    );
  }
}
