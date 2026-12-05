import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/spin/data/spin_repository.dart';
import 'package:dilki_mobile/features/wallet/spin/spin_congrats.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/prize_wheel.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Spin & win (no design frame yet): the Explore banner opens a prize wheel over a blurred Navy
// scrim. Spin (or a tap on the wheel) asks the server for the prize, the wheel turns for about
// 4 s and stops with that segment under the pointer, then the congratulations popup follows.

final _scrim = AppColors.navy.withValues(alpha: 0.64);

/// Opens the wheel. [onRecharge] runs when the user takes the prize to the store.
Future<void> showSpinWheel(BuildContext context, {required VoidCallback onRecharge}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.navy.withValues(alpha: 0),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, _) => SpinWheelPopup(onRecharge: onRecharge),
    transitionBuilder: (context, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: ScaleTransition(
        scale: Tween(begin: 0.9, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
        child: child,
      ),
    ),
  );
}

sealed class _Load {
  const _Load();
}

class _Loading extends _Load {
  const _Loading();
}

class _Failed extends _Load {
  const _Failed();
}

class _Ready extends _Load {
  const _Ready(this.wheel);

  final SpinWheel wheel;
}

class SpinWheelPopup extends ConsumerStatefulWidget {
  const SpinWheelPopup({super.key, required this.onRecharge, this.random});

  final VoidCallback onRecharge;

  /// Where in the won segment the wheel stops (tests pass a seeded one).
  final math.Random? random;

  /// How long a spin turns.
  static const spinTime = Duration(milliseconds: 4200);

  @override
  ConsumerState<SpinWheelPopup> createState() => _SpinWheelPopupState();
}

class _SpinWheelPopupState extends ConsumerState<SpinWheelPopup> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: SpinWheelPopup.spinTime);
  late final _random = widget.random ?? math.Random();
  _Load _load = const _Loading();
  int _spinsLeft = 0;
  bool _asking = false;
  bool _failed = false;

  /// The wheel's rotation (turns) before and after the running spin.
  double _from = 0;
  double _to = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_fetch());
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _load = const _Loading());
    try {
      final wheel = await ref.read(spinRepositoryProvider).wheel();
      if (!mounted) return;
      setState(() {
        _load = _Ready(wheel);
        _spinsLeft = wheel.spinsLeft;
      });
    } on AppFailure {
      if (mounted) setState(() => _load = const _Failed());
    }
  }

  bool get _spinning => _asking || _turn.isAnimating;

  double get _turns => _from + (_to - _from) * Curves.easeOutQuart.transform(_turn.value);

  Future<void> _spin() async {
    final load = _load;
    if (load is! _Ready || _spinning || _spinsLeft <= 0) return;
    setState(() {
      _asking = true;
      _failed = false;
    });
    final SpinPrize prize;
    try {
      prize = await ref.read(spinRepositoryProvider).spin();
    } on AppFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _asking = false;
        if (e is ApiFailure && {'SPIN_CAMPAIGN_CHANGED', 'PROMOTION_BUDGET_EXHAUSTED'}.contains(e.code)) {
          unawaited(_fetch());
        }
        if (e is ApiFailure && e.code == 'SPIN_USED') {
          _spinsLeft = 0;
        } else {
          _failed = true;
        }
      });
      return;
    }
    if (!mounted) return;
    final segments = load.wheel.segments;
    final n = segments.length;
    // A persisted award must match the displayed wheel exactly.
    final index = prize.segmentId == null
        ? segments.indexOf(prize.discountPercent)
        : segments.map((p) => p.toString()).toList().indexOf(prize.segmentId!);
    if (index < 0) {
      setState(() {
        _asking = false;
        _failed = true;
      });
      await _fetch();
      return;
    }
    // Segment i is on top when the wheel has turned -i/n (mod 1); stop a little off its center.
    final jitter = (_random.nextDouble() - 0.5) * 0.6 / n;
    final current = _turns;
    final base = current.floorToDouble() + 6;
    final target = base + ((1 - index / n) % 1) + jitter;
    final reduce = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _asking = false;
      _from = current;
      _to = target;
      _spinsLeft = prize.spinsLeft;
    });
    _turn.duration = reduce ? const Duration(milliseconds: 300) : SpinWheelPopup.spinTime;
    await _turn.forward(from: 0);
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    unawaited(showSpinCongrats(navigator.context, prize: prize, onRecharge: widget.onRecharge));
  }

  static const _headline = FStyle(size: 30, weight: FontWeight.w700, lineHeight: 36, letterSpacing: -0.6);
  static const _eyebrow = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 28, letterSpacing: -0.2);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final load = _load;
    // A spin the server already counted must end on screen: no closing while it runs (the
    // scrim and back both go through maybePop).
    return PopScope(
      canPop: !_spinning,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: ColoredBox(color: _scrim),
                ),
              ),
            ),
            Positioned(
              right: 16,
              top: mq.padding.top + 8,
              child: TopBarButton(
                glyph: LucideGlyph.x,
                semanticLabel: l.spinClose,
                onDark: true,
                onTap: _spinning ? null : () => Navigator.of(context).pop(),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 360, maxHeight: mq.size.height - mq.padding.vertical - 100),
                  child: SingleChildScrollView(
                    child: Semantics(
                      scopesRoute: true,
                      namesRoute: true,
                      explicitChildNodes: true,
                      label: l.spinTitle,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FText(
                            l.spinEyebrow,
                            style: _eyebrow,
                            color: AppColors.cream,
                            align: TextAlign.center,
                            maxLines: 1,
                          ),
                          Semantics(
                            header: true,
                            child: FText(
                              l.spinTitle,
                              style: _headline,
                              color: AppColors.white,
                              align: TextAlign.center,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(height: 20),
                          AspectRatio(
                            aspectRatio: 1,
                            child: switch (load) {
                              _Loading() => const Center(child: DilkiSpinner(color: AppColors.white, radius: 14)),
                              _Failed() => Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FText(
                                      l.spinLoadError,
                                      style: AppText.bodyMedium,
                                      color: AppColors.white,
                                      align: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: 180,
                                      child: DilkiButton(
                                        label: l.spinRetry,
                                        kind: DilkiButtonKind.secondary,
                                        onPressed: _fetch,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _Ready(:final wheel) => _Wheel(
                                labels: [for (final p in wheel.segments) l.spinSegment(p)],
                                turns: _turn,
                                value: () => _turns,
                                onTap: _spinsLeft > 0 && !_spinning ? _spin : null,
                              ),
                            },
                          ),
                          if (load is _Ready && load.wheel.maxDiscountPaise > 0) ...[
                            const SizedBox(height: 8),
                            FText(
                              l.promoTerms(
                                rupeeAmount(load.wheel.maxDiscountPaise),
                                rupeeAmount(load.wheel.minRechargePaise),
                              ),
                              style: AppText.caption,
                              color: AppColors.white,
                              align: TextAlign.center,
                            ),
                            FText(
                              l.promoSpinOdds,
                              style: AppText.caption,
                              color: AppColors.white,
                              align: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 24),
                          if (load is _Ready) ...[
                            Center(
                              child: SizedBox(
                                width: 220,
                                child: DilkiButton(
                                  label: _spinning ? l.spinSpinning : l.spinButton,
                                  kind: DilkiButtonKind.coral,
                                  loading: _asking,
                                  onPressed: _spinsLeft > 0 && !_spinning ? _spin : null,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Semantics(
                              liveRegion: true,
                              child: FText(
                                _failed
                                    ? l.spinFailed
                                    : _spinsLeft > 0
                                    ? l.spinLeft(_spinsLeft)
                                    : l.spinNoneLeft,
                                style: AppText.label,
                                color: _failed ? AppColors.cream : AppColors.white.withValues(alpha: 0.8),
                                align: TextAlign.center,
                                maxLines: 2,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The wheel and its pointer; repaints on [turns] only.
class _Wheel extends StatelessWidget {
  const _Wheel({required this.labels, required this.turns, required this.value, required this.onTap});

  final List<String> labels;
  final Animation<double> turns;
  final double Function() value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      button: onTap != null,
      label: l.spinWheelSemantics(labels.join(', ')),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, c) {
            final d = c.biggest.shortestSide;
            return Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: d * 0.06,
                  width: d * 0.88,
                  height: d * 0.88,
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: turns,
                      builder: (context, _) => CustomPaint(
                        painter: PrizeWheelPainter(labels: labels, turns: value()),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  width: d * 0.11,
                  height: d * 0.15,
                  child: const CustomPaint(painter: WheelPointerPainter()),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
