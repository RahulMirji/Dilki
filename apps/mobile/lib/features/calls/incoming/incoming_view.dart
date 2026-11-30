import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_countdown.dart';
import 'package:dilki_mobile/features/calls/widgets/call_design.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Incoming calls use the same cream canvas and circular identity as outgoing and live calls.
/// Answer and Decline retain their existing callbacks and truthful pending/error states.
class IncomingView extends StatelessWidget {
  const IncomingView({
    super.key,
    required this.call,
    required this.photo,
    required this.missed,
    required this.accepting,
    required this.failed,
    required this.countdown,
    required this.recharged,
    required this.onMessage,
    required this.onDecline,
    required this.onAccept,
    required this.onBackToDashboard,
  });

  final CallSession call;

  /// The caller's photo (from the API), or null for fallback initials.
  final ImageProvider? photo;

  /// The countdown ran out (Auto-Declined).
  final bool missed;
  final bool accepting;

  /// Accept or Decline failed.
  final bool failed;

  /// The ticking countdown ([IncomingCountdown]); a slot so goldens can draw a still one.
  final Widget countdown;

  /// The caller's recharge badge text ("Recharged 5,000+"), or null to hide it.
  final String? recharged;
  final VoidCallback onMessage;
  final VoidCallback onDecline;
  final VoidCallback onAccept;
  final VoidCallback onBackToDashboard;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final video = call.kind == CallKind.video;
    final badge = recharged;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DilkiBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            CallPeerHeader(
              name: call.peer.name,
              subtitle: video ? l.incomingVideoCall : l.incomingVoiceCall,
              verified: call.peer.verified,
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final diameter = constraints.maxHeight < 250
                      ? 96.0
                      : constraints.maxHeight < 370
                      ? 128.0
                      : 160.0;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: (constraints.maxHeight - 48).clamp(0.0, double.infinity)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CallAvatar(name: call.peer.name, photo: photo, diameter: diameter),
                          if (missed || accepting) ...[
                            const SizedBox(height: 24),
                            Semantics(
                              liveRegion: true,
                              child: FText(
                                missed ? l.incomingAutoDeclined : l.incomingAccepting,
                                style: AppText.bodyMedium,
                                color: missed ? AppColors.error : AppColors.blue,
                                align: TextAlign.center,
                              ),
                            ),
                          ],
                          if (badge != null) ...[
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.76),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: FText(
                                badge,
                                style: AppText.caption,
                                color: AppColors.slate,
                                align: TextAlign.center,
                              ),
                            ),
                          ],
                          if (missed) ...[
                            const SizedBox(height: 16),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: FText(
                                l.incomingMissedBody,
                                style: AppText.body,
                                color: AppColors.slate,
                                align: TextAlign.center,
                              ),
                            ),
                          ] else ...[
                            const SizedBox(height: 28),
                            // The supplied countdown retains its deadline and announcements.
                            Center(child: countdown),
                          ],
                          if (failed && !missed) ...[
                            const SizedBox(height: 20),
                            Semantics(
                              liveRegion: true,
                              child: FText(
                                l.incomingActionFailed,
                                style: AppText.body,
                                color: AppColors.error,
                                align: TextAlign.center,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(24, 20, 24, 20 + bottom),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
              ),
              child: missed
                  ? DilkiButton(label: l.incomingBackToDashboard, onPressed: onBackToDashboard)
                  : CallControls(
                      actions: [
                        CallControlAction(
                          glyph: LucideGlyph.phoneOff,
                          label: l.callDecline,
                          destructive: true,
                          onPressed: accepting ? null : onDecline,
                        ),
                        CallControlAction(
                          glyph: video ? LucideGlyph.video : LucideGlyph.phone,
                          label: accepting ? l.incomingAccepting : l.callControlAnswer,
                          selected: true,
                          busy: accepting,
                          onPressed: accepting ? null : onAccept,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
