import 'package:dilki_mobile/l10n/app_localizations.dart';

import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';

/// "Camera access is off" (06A Permission-Denied, the camera dialog of 12): Open Settings
/// or Not now. A scrim tap does not dismiss it.
class CameraOffDialog extends StatelessWidget {
  const CameraOffDialog({super.key, required this.onOpenSettings, required this.onNotNow});

  final VoidCallback onOpenSettings;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiDialog(
      icon: LucideGlyph.camera,
      title: l.livePhotoCameraOffTitle,
      body: l.livePhotoCameraOffBody,
      actions: [
        DilkiButton(label: l.livePhotoOpenSettings, onPressed: onOpenSettings),
        DilkiButton(label: l.livePhotoNotNow, kind: DilkiButtonKind.ghost, onPressed: onNotNow),
      ],
    );
  }
}
