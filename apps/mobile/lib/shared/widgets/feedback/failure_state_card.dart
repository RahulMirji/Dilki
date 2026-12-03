import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Measured error content for pages and sheets. The surrounding route owns navigation.
/// A server Retry-After disables manual retry without starting another request automatically.
class FailureStateCard extends StatefulWidget {
  const FailureStateCard({
    super.key,
    required this.title,
    this.failure,
    this.fallbackBody,
    this.online,
    this.onRetry,
    this.retryLabel,
    this.onBack,
    this.backLabel,
    this.retrySeconds,
    this.busy = false,
    this.compact = false,
    this.clock,
  });

  final String title;
  final AppFailure? failure;
  final String? fallbackBody;
  final bool? online;
  final VoidCallback? onRetry;
  final String? retryLabel;
  final VoidCallback? onBack;
  final String? backLabel;

  /// When supplied, the feature controller owns the countdown (including zero at expiry).
  final int? retrySeconds;
  final bool busy;
  final bool compact;

  /// Injectable wall clock for cooldown tests without requiring a provider scope.
  final DateTime Function()? clock;

  @override
  State<FailureStateCard> createState() => _FailureStateCardState();
}

class _FailureStateCardState extends State<FailureStateCard> with WidgetsBindingObserver {
  DateTime? _retryAt;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCountdown();
  }

  @override
  void didUpdateWidget(FailureStateCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.failure, widget.failure) || oldWidget.retrySeconds != widget.retrySeconds) {
      _startCountdown();
    }
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  void _startCountdown() {
    _timer?.cancel();
    _timer = null;
    _retryAt = null;
    final failure = widget.failure;
    final wait = failure is ApiFailure ? failure.retryAfter : null;
    if (widget.retrySeconds != null ||
        FailureMessage.kindOf(failure) != FailureKind.rateLimited ||
        wait == null ||
        wait <= Duration.zero) {
      return;
    }
    _retryAt = _now().add(wait);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (_remaining == 0) {
        _timer?.cancel();
        _timer = null;
      }
    });
  }

  int get _remaining {
    if (widget.retrySeconds case final seconds?) return seconds > 0 ? seconds : 0;
    final deadline = _retryAt;
    if (deadline == null) return 0;
    final left = deadline.difference(_now()).inMilliseconds;
    return left > 0 ? (left / 1000).ceil() : 0;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final remaining = _remaining;
    final message = FailureMessage.resolve(
      l,
      failure: widget.failure,
      title: widget.title,
      fallbackBody: widget.fallbackBody,
      online: widget.online,
      retrySeconds: remaining,
    );
    if (message.kind == FailureKind.cancelled) return const SizedBox.shrink();
    final glyph = switch (message.kind) {
      FailureKind.offline || FailureKind.connection => LucideGlyph.wifiOff,
      FailureKind.timeout || FailureKind.rateLimited => LucideGlyph.clock,
      FailureKind.unauthorized || FailureKind.forbidden || FailureKind.security => LucideGlyph.lock,
      FailureKind.unavailable => LucideGlyph.userX,
      _ => LucideGlyph.cloudOff,
    };
    final canRetry = message.retryable && remaining == 0 && widget.online != false && !widget.busy;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Semantics(
          liveRegion: true,
          container: true,
          child: Glass(
            radius: 28,
            shadow: false,
            opacity: 0.66,
            child: Padding(
              padding: EdgeInsets.all(widget.compact ? 20 : 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: widget.compact ? 56 : 72,
                      height: widget.compact ? 56 : 72,
                      decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                      child: Center(
                        child: LucideIcon(glyph, size: widget.compact ? 26 : 32, color: AppColors.blue),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: FText(message.title, style: AppText.h3, align: TextAlign.center),
                  ),
                  const SizedBox(height: 10),
                  FText(message.body, style: AppText.body, color: AppColors.slate, align: TextAlign.center),
                  if (widget.onRetry != null && message.retryable) ...[
                    const SizedBox(height: 24),
                    DilkiButton(
                      label: remaining > 0
                          ? l.failureRetryIn(formatCountdown(Duration(seconds: remaining)))
                          : widget.retryLabel ?? l.systemRetry,
                      loading: widget.busy,
                      onPressed: canRetry
                          ? () {
                              if (_remaining == 0) widget.onRetry?.call();
                            }
                          : null,
                      iconLeft: remaining > 0 ? LucideGlyph.clock : LucideGlyph.refreshCw,
                    ),
                  ],
                  if (widget.onBack != null) ...[
                    const SizedBox(height: 8),
                    DilkiButton(
                      label: widget.backLabel ?? l.back,
                      kind: DilkiButtonKind.ghost,
                      onPressed: widget.busy ? null : widget.onBack,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Centers recovery content in the area supplied by its page, sheet, or panel.
/// If larger text exceeds that area, the content remains reachable by scrolling.
class FailureStateRegion extends StatelessWidget {
  const FailureStateRegion({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.controller,
    this.physics = const ClampingScrollPhysics(),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final ScrollController? controller;
  final ScrollPhysics physics;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      controller: controller,
      physics: physics,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.hasBoundedHeight ? constraints.maxHeight : 0),
        child: Padding(
          padding: padding,
          child: Center(child: child),
        ),
      ),
    ),
  );
}
