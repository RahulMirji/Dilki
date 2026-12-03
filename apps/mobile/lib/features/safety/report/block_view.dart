import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/safety/report/block_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';

/// The Block confirmation over the scrim (16's Block). A danger dialog like 28's Block: no
/// reason, no report. While the person loads, a skeleton title; if they cannot be loaded, the
/// error with Try again.
class BlockConfirmView extends StatelessWidget {
  const BlockConfirmView({
    super.key,
    required this.state,
    required this.deviceOnline,
    required this.onConfirm,
    required this.onCancel,
    required this.onRetryTarget,
  });

  final BlockState state;
  final bool deviceOnline;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final VoidCallback onRetryTarget;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final target = state.target;
    if (state.phase == BlockPhase.targetFailed) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: FailureStateCard(
          title: l.reportTargetFailed,
          failure: state.failure,
          online: deviceOnline,
          onRetry: onRetryTarget,
          retryLabel: l.reportRetry,
          onBack: onCancel,
          backLabel: l.blockCancel,
        ),
      );
    }
    if (target == null) {
      return Center(
        child: Semantics(label: l.reportLoading, child: const Skeleton(width: 240, height: 24)),
      );
    }
    final busy = state.phase == BlockPhase.blocking;
    final message = switch (state.phase) {
      _ when !deviceOnline => l.blockFailedOffline(target.name),
      BlockPhase.offline || BlockPhase.failed => FailureMessage.resolve(
        l,
        failure: state.failure,
        title: l.blockFailed(target.name),
        online: deviceOnline,
      ).description,
      _ => null,
    };
    return DilkiDialog(
      icon: LucideGlyph.userX,
      iconColor: AppColors.error,
      iconBackground: AppColors.coralTint,
      title: l.blockConfirmTitle(target.name),
      body: l.blockConfirmBody,
      actions: [
        if (message != null) Semantics(liveRegion: true, child: InlineMessage(message: message)),
        DilkiButton(
          label: l.blockConfirm,
          kind: DilkiButtonKind.destructive,
          loading: busy,
          onPressed:
              deviceOnline &&
                  !busy &&
                  (state.failure == null ||
                      state.failure is CancelledFailure ||
                      FailureMessage.resolve(l, failure: state.failure, title: l.blockFailed(target.name)).retryable)
              ? onConfirm
              : null,
        ),
        DilkiButton(label: l.blockCancel, kind: DilkiButtonKind.ghost, onPressed: busy ? null : onCancel),
      ],
    );
  }
}
