import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The call routes own their full canvas and safe areas, including navigation chrome.
class CallCanvas extends StatelessWidget {
  const CallCanvas({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: DilkiBackground(child: SafeArea(child: child)),
  );
}

class CallBrandHeader extends StatelessWidget {
  const CallBrandHeader({super.key, required this.subtitle, this.trailing});
  final String subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.of(context).brandName,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.blue),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.slate),
              ),
            ],
          ),
        ),
        if (trailing != null) Positioned(right: 0, child: trailing!),
      ],
    ),
  );
}

/// The call owns this header. Minimize is a UI hook until native floating calls are available.
class CallPeerHeader extends StatelessWidget {
  const CallPeerHeader({
    super.key,
    required this.name,
    required this.subtitle,
    this.verified = false,
    this.onMinimize,
    this.onSafety,
    this.overVideo = false,
  });
  final String name;
  final String subtitle;
  final bool verified;
  final VoidCallback? onMinimize;
  final VoidCallback? onSafety;
  final bool overVideo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final foreground = overVideo ? AppColors.white : AppColors.navy;
    final textShadow = overVideo
        ? [Shadow(color: AppColors.navy.withValues(alpha: .72), blurRadius: 8, offset: const Offset(0, 1))]
        : null;
    Widget button(LucideGlyph? icon, String label, VoidCallback? onTap) => Semantics(
      label: label,
      button: true,
      enabled: onTap != null,
      child: ExcludeSemantics(
        child: Material(
          color: overVideo ? AppColors.navy.withValues(alpha: .52) : AppColors.white.withValues(alpha: .72),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: icon == null
                    ? CustomPaint(
                        size: const Size.square(23),
                        painter: _MinimizeCallPainter(onTap == null ? AppColors.tertiary : foreground),
                      )
                    : LucideIcon(icon, color: onTap == null ? AppColors.tertiary : foreground, size: 23),
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          button(LucideGlyph.shield, l.inCallSafety, onSafety),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: foreground,
                            shadows: textShadow,
                          ),
                        ),
                      ),
                      if (verified) ...[
                        const SizedBox(width: 4),
                        Semantics(
                          label: l.callVerified,
                          child: LucideIcon(
                            LucideGlyph.badgeCheck,
                            color: overVideo ? AppColors.white : AppColors.blue,
                            size: 17,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: overVideo ? AppColors.white.withValues(alpha: .94) : AppColors.slate,
                      shadows: textShadow,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          button(null, l.callMinimize, onMinimize),
        ],
      ),
    );
  }
}

/// Inward arrows match the future floating-call action without an icon-font dependency.
class _MinimizeCallPainter extends CustomPainter {
  const _MinimizeCallPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final path = Path()
      ..moveTo(21, 3)
      ..lineTo(14, 10)
      ..moveTo(14, 4)
      ..lineTo(14, 10)
      ..lineTo(20, 10)
      ..moveTo(3, 21)
      ..lineTo(10, 14)
      ..moveTo(4, 14)
      ..lineTo(10, 14)
      ..lineTo(10, 20);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_MinimizeCallPainter oldDelegate) => oldDelegate.color != color;
}

/// A single circular component for peer identity, including loading/error fallbacks.
class CallAvatar extends StatelessWidget {
  const CallAvatar({super.key, required this.name, this.photo, this.diameter = 112, this.speaking = false});
  final String name;
  final ImageProvider? photo;
  final double diameter;
  final bool speaking;
  @override
  Widget build(BuildContext context) {
    final initial = name.trim().characters.firstOrNull?.toUpperCase();
    final fallback = ColoredBox(
      color: AppColors.blueTint,
      child: Center(
        child: initial == null
            ? LucideIcon(LucideGlyph.user, size: diameter * .4, color: AppColors.blue)
            : Text(
                initial,
                style: TextStyle(fontSize: diameter * .36, fontWeight: FontWeight.w700, color: AppColors.blue),
              ),
      ),
    );
    return Semantics(
      image: true,
      label: AppLocalizations.of(context).callPhotoOf(name),
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180),
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: speaking ? AppColors.blue : AppColors.white, width: speaking ? 3 : 2),
            boxShadow: [
              BoxShadow(color: AppColors.blue.withValues(alpha: .08), blurRadius: 18, offset: const Offset(0, 5)),
            ],
          ),
          child: ClipOval(
            child: photo == null
                ? fallback
                : Image(
                    image: photo!,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => fallback,
                    frameBuilder: (_, child, frame, synchronous) => synchronous || frame != null ? child : fallback,
                  ),
          ),
        ),
      ),
    );
  }
}

class CallIdentity extends StatelessWidget {
  const CallIdentity({
    super.key,
    required this.name,
    this.photo,
    this.verified = false,
    this.status,
    this.speaking = false,
    this.avatarDiameter = 112,
    this.nameSize = 28,
  });
  final String name;
  final ImageProvider? photo;
  final bool verified;
  final Widget? status;
  final bool speaking;
  final double avatarDiameter;
  final double nameSize;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CallAvatar(name: name, photo: photo, speaking: speaking, diameter: avatarDiameter),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: nameSize, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.navy),
              ),
            ),
            if (verified) ...[
              const SizedBox(width: 6),
              Semantics(
                label: AppLocalizations.of(context).callVerified,
                child: const LucideIcon(LucideGlyph.badgeCheck, size: 21, color: AppColors.blue),
              ),
            ],
          ],
        ),
        if (status != null) ...[
          const SizedBox(height: 8),
          DefaultTextStyle(
            style: const TextStyle(fontSize: 16, height: 1.4, color: AppColors.slate),
            textAlign: TextAlign.center,
            child: status!,
          ),
        ],
      ],
    ),
  );
}

@immutable
class CallControlAction {
  const CallControlAction({
    required this.glyph,
    required this.label,
    this.onPressed,
    this.selected = false,
    this.destructive = false,
    this.busy = false,
  });
  final LucideGlyph glyph;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final bool destructive;
  final bool busy;
}

/// Shared rounded call tray. Voice uses a 3 by 2 grid; video uses five icon-only controls.
class CallControls extends StatelessWidget {
  const CallControls({super.key, required this.actions, this.overVideo = false, this.columns, this.showLabels = true});
  final List<CallControlAction> actions;
  final bool overVideo;
  final int? columns;
  final bool showLabels;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = columns ?? actions.length;
      final compact = MediaQuery.sizeOf(context).height < 720;
      final maxDiameter = showLabels && !compact ? 64.0 : 56.0;
      final diameter = ((constraints.maxWidth - 24) / count - 4).clamp(48.0, maxDiameter);
      final padding = showLabels && !compact ? 20.0 : 12.0;
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: padding),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: .9),
          borderRadius: BorderRadius.circular(showLabels ? 40 : 44),
          border: Border.all(color: AppColors.white.withValues(alpha: .85)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var start = 0; start < actions.length; start += count) ...[
              if (start > 0) SizedBox(height: compact ? 12 : 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = start; index < start + count; index++)
                    Expanded(
                      child: index < actions.length
                          ? _Control(action: actions[index], diameter: diameter, showLabel: showLabels)
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _Control extends StatelessWidget {
  const _Control({required this.action, required this.diameter, required this.showLabel});
  final CallControlAction action;
  final double diameter;
  final bool showLabel;
  @override
  Widget build(BuildContext context) {
    final enabled = action.onPressed != null && !action.busy;
    final language = Localizations.localeOf(context).languageCode;
    final compactScript = language == 'ta' || language == 'te';
    final background = action.destructive
        ? AppColors.error
        : !enabled
        ? AppColors.disabledButton.withValues(alpha: .65)
        : action.selected
        ? AppColors.blue
        : AppColors.blueTint.withValues(alpha: .68);
    final foreground = action.destructive || action.selected
        ? AppColors.white
        : enabled
        ? AppColors.navy
        : AppColors.disabledText;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: action.selected,
      label: action.label,
      onTap: enabled ? action.onPressed : null,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PressFeedback(
                enabled: enabled,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: enabled && !action.destructive
                        ? [
                            BoxShadow(
                              color: AppColors.navy.withValues(alpha: .10),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Material(
                    color: background,
                    shape: CircleBorder(
                      side: BorderSide(
                        color: action.selected
                            ? AppColors.white.withValues(alpha: .22)
                            : AppColors.blue.withValues(alpha: enabled ? .14 : .06),
                        style: action.destructive ? BorderStyle.none : BorderStyle.solid,
                      ),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: enabled ? action.onPressed : null,
                      child: SizedBox.square(
                        dimension: diameter,
                        child: Center(
                          child: action.busy
                              ? SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
                                )
                              : action.destructive
                              ? CustomPaint(size: const Size.square(28), painter: _EndCallPainter(foreground))
                              : AnimatedSwitcher(
                                  duration: AppMotion.duration(context, AppMotion.quick),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeOutCubic,
                                  child: LucideIcon(
                                    action.glyph,
                                    key: ValueKey((action.glyph, action.selected)),
                                    color: foreground,
                                    size: 24,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (showLabel) ...[
                const SizedBox(height: 8),
                Text(
                  action.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compactScript ? 11.5 : 13,
                    height: 1.25,
                    fontWeight: FontWeight.w500,
                    color: enabled || action.busy ? AppColors.navy : AppColors.tertiary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A filled, horizontal hang-up handset, shared by End, Cancel and Decline.
/// It uses the existing vector canvas so no icon font or image asset is needed.
class _EndCallPainter extends CustomPainter {
  const _EndCallPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final handset = Path()
      ..moveTo(2.1, 10.5)
      ..cubicTo(7.6, 4.6, 16.4, 4.6, 21.9, 10.5)
      ..quadraticBezierTo(22.7, 11.3, 21.9, 12.1)
      ..lineTo(18.9, 15.1)
      ..quadraticBezierTo(18.2, 15.8, 17.4, 15.2)
      ..lineTo(14.7, 13.2)
      ..quadraticBezierTo(14.2, 12.8, 14.2, 12.1)
      ..lineTo(14.2, 9.9)
      ..cubicTo(12.75, 9.5, 11.25, 9.5, 9.8, 9.9)
      ..lineTo(9.8, 12.1)
      ..quadraticBezierTo(9.8, 12.8, 9.3, 13.2)
      ..lineTo(6.6, 15.2)
      ..quadraticBezierTo(5.8, 15.8, 5.1, 15.1)
      ..lineTo(2.1, 12.1)
      ..quadraticBezierTo(1.3, 11.3, 2.1, 10.5)
      ..close();
    canvas.translate(0, 1);
    canvas.drawPath(handset, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_EndCallPainter oldDelegate) => oldDelegate.color != color;
}
