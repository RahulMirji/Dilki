import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/calls/data/calls_models.dart';
import 'package:frndu_mobile/features/calls/ringing/ringing_controller.dart';
import 'package:frndu_mobile/features/calls/widgets/call_button.dart';
import 'package:frndu_mobile/features/calls/widgets/call_halo.dart';
import 'package:frndu_mobile/features/calls/widgets/waveform.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/action_area.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// 17 Outbound Ringing, drawn from its inputs (`ringing()` in `_gen/screens_f.py`).
class RingingView extends StatelessWidget {
  const RingingView({
    super.key,
    required this.kind,
    required this.phase,
    required this.call,
    required this.offline,
    required this.photo,
    required this.muted,
    required this.speaker,
    required this.onMute,
    required this.onCancel,
    required this.onSpeaker,
    required this.onBackToProfile,
  });

  final CallKind kind;
  final RingingPhase phase;

  /// The call once known (peer, rate); null while it is being placed.
  final CallSession? call;
  final bool offline;

  /// The host's photo (from the API), or null for the Coral Tint disc.
  final ImageProvider? photo;
  final bool muted;
  final bool speaker;
  final VoidCallback onMute;
  final VoidCallback onCancel;
  final VoidCallback onSpeaker;
  final VoidCallback onBackToProfile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dy = MediaQuery.paddingOf(context).top - 47;
    final peer = call?.peer;
    final name = peer?.name;

    final endTexts = offline
        ? (l.ringOfflineTitle, name == null ? l.ringOfflineBodyNoName : l.ringOfflineBody(name))
        : switch (phase) {
            RingingPhase.unavailable => (l.ringUnavailableTitle, l.ringNotCharged),
            RingingPhase.dropped || RingingPhase.insufficientBalance => (l.ringDroppedTitle, l.ringDroppedBody),
            _ => null,
          };

    final children = <Widget>[
      Positioned(
        left: 0,
        right: 0,
        top: 63 + dy,
        child: Center(
          child: _ModePill(kind: kind, label: kind == CallKind.video ? l.ringVideoCall : l.ringVoiceCall),
        ),
      ),
    ];

    if (endTexts != null) {
      final (title, body) = endTexts;
      children.addAll([
        _halo(l, 300 + dy, peer, rings: false, dots: false, dim: true, online: false),
        Positioned(
          left: 35,
          width: 320,
          top: 420 + dy,
          child: Semantics(
            liveRegion: true,
            child: Column(
              children: [
                FText(title, style: AppText.h2, align: TextAlign.center),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: FText(body, style: AppText.body, align: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ActionArea(
            children: [FrnduButton(label: l.ringBackToProfile, onPressed: onBackToProfile)],
          ),
        ),
      ]);
      return FrnduBackground(child: Stack(children: children));
    }

    final busy = phase == RingingPhase.busy;
    final title = switch (phase) {
      RingingPhase.connecting || RingingPhase.connected => l.ringConnecting,
      RingingPhase.busy when name != null => l.ringBusyTitle(name),
      _ => name == null ? l.ringCallingNoName : l.ringCalling(name),
    };
    final rate = call?.ratePerMinute;
    final cancelling = phase == RingingPhase.cancelling || phase == RingingPhase.cancelled;

    children.addAll([
      Positioned(
        left: 35,
        width: 320,
        top: 111 + dy,
        child: Semantics(
          liveRegion: true,
          child: Column(
            children: [
              FText(title, style: AppText.h2, align: TextAlign.center),
              if (busy)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: FText(l.ringBusyBody, style: AppText.body, align: TextAlign.center),
                )
              else if (rate != null)
                // gem_text(): the 15 px gem at baseline - 12.75 (rounded), 4 px, then the text.
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LucideIcon(LucideGlyph.gem, size: 15, color: AppColors.blue),
                      const SizedBox(width: 4),
                      _Line(l.ringRate(rate), style: _rate, baseline: 13),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      if (peer != null) ...[
        _halo(l, 352 + dy, peer, rings: !busy, dots: true, dim: busy, online: !busy),
        Positioned(
          // The frame centres the name at x 184 with the badge 4.5 px after it: the pair is
          // centred on 198.25.
          left: 0,
          right: -6.5,
          top: 486 + dy,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(child: _Line(peer.name, style: _name, baseline: 18)),
              if (peer.verified) ...[
                const SizedBox(width: 4.5),
                LucideIcon(LucideGlyph.badgeCheck, size: 24, color: AppColors.blue, semanticLabel: l.callVerified),
              ],
            ],
          ),
        ),
        Positioned(
          // The frame's rating and language line spans x 104 to 330: centred on 217.
          left: 44,
          right: 0,
          top: 520 + dy,
          child: _PeerFacts(peer: peer),
        ),
      ],
      Positioned(
        left: 45,
        width: 300,
        top: 600 - Waveform.height / 2 + dy,
        child: Waveform(live: phase == RingingPhase.ringing),
      ),
      Positioned(
        left: 96 - 50,
        top: 730 - 32 + dy,
        child: CallButton(
          glyph: LucideGlyph.micOff,
          label: l.callMute,
          kind: muted ? CallButtonKind.on : CallButtonKind.glass,
          onPressed: cancelling ? null : onMute,
        ),
      ),
      Positioned(
        left: 195 - 50,
        top: 730 - 38 + dy,
        child: CallButton(
          glyph: LucideGlyph.phoneOff,
          label: l.callCancel,
          kind: CallButtonKind.end,
          diameter: 76,
          labelColor: AppColors.navy,
          loading: cancelling,
          onPressed: onCancel,
        ),
      ),
      Positioned(
        left: 294 - 50,
        top: 730 - 32 + dy,
        child: CallButton(
          glyph: LucideGlyph.volume2,
          label: l.callSpeaker,
          kind: speaker ? CallButtonKind.on : CallButtonKind.glass,
          onPressed: cancelling ? null : onSpeaker,
        ),
      ),
    ]);
    return FrnduBackground(child: Stack(children: children));
  }

  Widget _halo(
    AppLocalizations l,
    double cy,
    CallPeer? peer, {
    required bool rings,
    required bool dots,
    required bool dim,
    required bool online,
  }) {
    return Positioned(
      left: 195 - CallHalo.extent / 2,
      top: cy - CallHalo.extent / 2,
      child: CallHalo(
        photo: photo,
        rings: rings,
        dots: dots,
        dim: dim,
        online: online,
        semanticLabel: peer == null ? null : l.callPhotoOf(peer.name),
      ),
    );
  }

  static const _rate = FStyle(size: 15, weight: FontWeight.w400, lineHeight: 22, color: AppColors.slate);
  static const _name = FStyle(size: 26, weight: FontWeight.w700, lineHeight: 34, letterSpacing: -0.4);
}

/// "★ 4.8 (120) | 文A Hindi · English"; each half hides when its data is absent.
class _PeerFacts extends StatelessWidget {
  const _PeerFacts({required this.peer});

  final CallPeer peer;

  static const _value = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20);
  static const _muted = FStyle(size: 14, weight: FontWeight.w400, lineHeight: 20, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rating = peer.rating;
    final reviews = peer.reviewCount;
    final langs = peer.languages;
    final hasRating = rating != null;
    final hasLangs = langs.isNotEmpty;
    if (!hasRating && !hasLangs) return const SizedBox.shrink();
    final ratingText = rating?.toStringAsFixed(1);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ratingText != null)
          MergeSemantics(
            child: Semantics(
              label: reviews == null ? ratingText : l.callRatingLabel(ratingText, reviews),
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LucideIcon(LucideGlyph.star, size: 18, color: AppColors.warning),
                  const SizedBox(width: 6),
                  _Line(ratingText, style: _value, baseline: 15),
                  if (reviews != null) ...[const SizedBox(width: 5), _Line('($reviews)', style: _muted, baseline: 15)],
                ],
              ),
            ),
          ),
        if (hasRating && hasLangs) ...[
          const SizedBox(width: 11.5),
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: SizedBox(width: 1, height: 16, child: ColoredBox(color: AppColors.border)),
          ),
          const SizedBox(width: 13),
        ],
        if (hasLangs) ...[
          const LucideIcon(LucideGlyph.languages, size: 18, color: AppColors.slate),
          const SizedBox(width: 6),
          Flexible(child: _Line(langs.join(' · '), style: _muted, baseline: 15)),
        ],
      ],
    );
  }
}

/// One line of text on an explicit baseline (the generator's `t1()`).
class _Line extends StatelessWidget {
  const _Line(this.text, {required this.style, required this.baseline});

  final String text;
  final FStyle style;
  final double baseline;

  @override
  Widget build(BuildContext context) => BaselineBox(
    baseline: baseline,
    style: style,
    child: FText(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}

/// The frosted "Video call" / "Voice call" pill: `g-glass` fill, White 1 px edge, `sh-sm`.
class _ModePill extends StatelessWidget {
  const _ModePill({required this.kind, required this.label});

  final CallKind kind;
  final String label;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _PillPainter(),
      child: SizedBox(
        height: 32,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: LucideIcon(
                  kind == CallKind.video ? LucideGlyph.video : LucideGlyph.phone,
                  size: 18,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(width: 6),
              BaselineBox(
                baseline: 21,
                style: AppText.label,
                child: FText(label, style: AppText.label, color: AppColors.blue, maxLines: 1),
              ),
            ],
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
    final rect = Offset.zero & size;
    final rrect = svgRRect(rect, size.height / 2);
    paintSvgShadow(canvas, rrect, AppShadows.small, alphaFrom: AppGradients.glass);
    canvas.drawRRect(rrect, Paint()..shader = AppGradients.glass.shader(rect));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(_PillPainter old) => false;
}
