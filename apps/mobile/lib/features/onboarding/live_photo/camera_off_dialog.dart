import 'package:flutter/widgets.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/buttons/frndu_button.dart';
import '../../../shared/widgets/dialogs/frndu_dialog.dart';
import '../../../shared/widgets/icons/lucide_icon.dart';

/// "Camera access is off" (06A Permission-Denied, the camera dialog of 12): Open Settings
/// or Not now. A scrim tap does not dismiss it.
class CameraOffDialog extends StatelessWidget {
  const CameraOffDialog({super.key, required this.onOpenSettings, required this.onNotNow});

  final VoidCallback onOpenSettings;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FrnduDialog(
      icon: LucideGlyph.camera,
      title: l.livePhotoCameraOffTitle,
      body: l.livePhotoCameraOffBody,
      actions: [
        FrnduButton(label: l.livePhotoOpenSettings, onPressed: onOpenSettings),
        FrnduButton(label: l.livePhotoNotNow, kind: FrnduButtonKind.ghost, onPressed: onNotNow),
      ],
    );
  }
}
