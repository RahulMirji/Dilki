import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/center_state.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// What 64 shows; `SystemStateScreen` builds it from the route reason and `GET /config`.
sealed class SystemStateUi {
  const SystemStateUi();
}

/// No-Internet; [retrying] is the Retrying frame (the launch checks are running again).
class NoInternetUi extends SystemStateUi {
  const NoInternetUi({this.retrying = false});

  final bool retrying;
}

/// Server-Error, with the error [code] the API returned when there is one.
class ServerErrorUi extends SystemStateUi {
  const ServerErrorUi({this.code, this.retrying = false});

  final String? code;
  final bool retrying;
}

/// Maintenance: [message] (the heading) and [eta] come from `GET /config`; the app checks
/// again every [retryEvery].
class MaintenanceUi extends SystemStateUi {
  const MaintenanceUi({this.message, this.eta, this.retryEvery});

  final String? message;
  final DateTime? eta;
  final Duration? retryEvery;
}

class ForceUpdateUi extends SystemStateUi {
  const ForceUpdateUi();
}

class RegionUnavailableUi extends SystemStateUi {
  const RegionUnavailableUi();
}

/// 64 Global System States (`center_state()` frames of `gen_64`), drawn from [state]. A null
/// [onUpdate] or [onContactSupport] means the link is missing from the config: the button is
/// not shown.
class SystemStateView extends StatelessWidget {
  const SystemStateView({
    super.key,
    required this.state,
    this.onRetry,
    this.onOpenSettings,
    this.onCopyCode,
    this.onUpdate,
    this.onContactSupport,
  });

  final SystemStateUi state;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onCopyCode;
  final VoidCallback? onUpdate;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final onUpdate = this.onUpdate;
    final onContactSupport = this.onContactSupport;
    return switch (state) {
      NoInternetUi(:final retrying) => CenterState(
        glyph: LucideGlyph.wifiOff,
        title: l.systemNoInternetTitle,
        body: l.systemNoInternetBody,
        actions: [
          DilkiButton(label: l.systemRetry, onPressed: onRetry, loading: retrying),
          DilkiButton(label: l.systemOpenSettings, onPressed: onOpenSettings, kind: DilkiButtonKind.ghost),
        ],
      ),
      ServerErrorUi(:final code, :final retrying) => CenterState(
        glyph: LucideGlyph.alertTriangle,
        color: AppColors.warning,
        background: AppColors.creamSurface,
        title: l.systemServerErrorTitle,
        body: l.systemServerErrorBody,
        extra: code == null
            ? null
            : _ErrorCodePill(label: l.systemErrorCode(code), copyHint: l.systemCopyErrorCode, onCopy: onCopyCode),
        actions: [DilkiButton(label: l.systemRetry, onPressed: onRetry, loading: retrying)],
      ),
      MaintenanceUi(:final message, :final eta, :final retryEvery) => CenterState(
        glyph: LucideGlyph.wrench,
        title: message,
        body: _maintenanceBody(l, eta, retryEvery),
        actions: [
          if (retryEvery != null)
            FText(l.systemMaintenanceRetryEvery(retryEvery.inSeconds), style: AppText.notice, align: TextAlign.center),
        ],
      ),
      ForceUpdateUi() => CenterState(
        glyph: LucideGlyph.download,
        title: l.systemForceUpdateTitle,
        body: l.systemForceUpdateBody,
        actions: [if (onUpdate != null) DilkiButton(label: l.systemUpdateNow, onPressed: onUpdate)],
      ),
      RegionUnavailableUi() => CenterState(
        glyph: LucideGlyph.globe,
        title: l.systemRegionTitle,
        body: l.systemRegionBody,
        actions: [
          if (onContactSupport != null)
            DilkiButton(label: l.systemContactSupport, onPressed: onContactSupport, kind: DilkiButtonKind.ghost),
        ],
      ),
    };
  }

  /// "Back by 2:30 PM. We will retry automatically.": the time only when the config has an
  /// ETA, the promise only when it has the retry interval.
  static String? _maintenanceBody(AppLocalizations l, DateTime? eta, Duration? retryEvery) {
    final parts = [
      if (eta != null) l.systemMaintenanceBackBy(eta.toLocal()),
      if (retryEvery != null) l.systemMaintenanceAutoRetry,
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }
}

/// The copyable error code of Server-Error: a White pill 36 high (radius 18, 1 px Border),
/// the 13/600 Slate label on the baseline 23 with its center 12 px left of the pill's, and
/// the 18 px copy icon 11 px after it. The touch area runs 12 px below the pill (48 high).
class _ErrorCodePill extends StatelessWidget {
  const _ErrorCodePill({required this.label, required this.copyHint, required this.onCopy});

  final String label;
  final String copyHint;
  final VoidCallback? onCopy;

  static final _style = AppText.notice.copyWith(weight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      onTapHint: copyHint,
      onTap: onCopy,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onCopy,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CustomPaint(
            painter: const _PillPainter(),
            child: SizedBox(
              height: 36,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 0, 21, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: BaselineBox(
                        baseline: 23,
                        style: _style,
                        child: FText(
                          label,
                          style: _style,
                          color: AppColors.slate,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    const Padding(
                      padding: EdgeInsets.only(top: 9),
                      child: LucideIcon(LucideGlyph.copy, size: 18, color: AppColors.slate),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillPainter extends CustomPainter {
  const _PillPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, 18);
    canvas.drawRRect(rrect, Paint()..color = AppColors.white);
    // SVG strokes are centered on the edge: half outside, half inside.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.border,
    );
  }

  @override
  bool shouldRepaint(_PillPainter oldDelegate) => false;
}
