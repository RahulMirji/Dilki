import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The centered glass shortcut; only its blue call-icon circle moves.
class HomeQuickMatchButton extends StatefulWidget {
  const HomeQuickMatchButton({super.key, required this.label, required this.onTap, this.active = true});

  final String label;
  final VoidCallback onTap;
  final bool active;

  static const height = 48.0;

  @override
  State<HomeQuickMatchButton> createState() => _HomeQuickMatchButtonState();
}

class _HomeQuickMatchButtonState extends State<HomeQuickMatchButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _style = FStyle(size: 14, weight: FontWeight.w700, lineHeight: 20);
  late final AnimationController _shake;
  Timer? _swapTimer;
  bool _video = false;
  bool _running = false;
  bool _motionAllowed = false;
  late bool _foreground;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 440));
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.of(context)?.isCurrent != false;
    _syncAttention();
  }

  @override
  void didUpdateWidget(HomeQuickMatchButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAttention();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _foreground = state == AppLifecycleState.resumed;
      _syncAttention();
    });
  }

  void _syncAttention() {
    final running = widget.active && _foreground && _motionAllowed;
    if (running == _running) return;
    _running = running;
    _swapTimer?.cancel();
    _swapTimer = null;
    _shake.stop();
    _shake.value = 0;
    _video = false;
    if (running) {
      _swapTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        setState(() => _video = !_video);
        unawaited(_shake.forward(from: 0));
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _swapTimer?.cancel();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glyph = _video ? LucideGlyph.video : LucideGlyph.phone;
    final radius = BorderRadius.circular(24);
    return Semantics(
      button: true,
      enabled: widget.active,
      label: widget.label,
      onTap: widget.active ? widget.onTap : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.active ? widget.onTap : null,
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(color: AppColors.navy.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 5)),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: AppColors.white.withValues(alpha: 0.94), width: 1.2),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.white.withValues(alpha: 0.84),
                        AppColors.white.withValues(alpha: 0.58),
                        AppColors.white.withValues(alpha: 0.74),
                      ],
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 150, minHeight: HomeQuickMatchButton.height),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: _shake,
                            builder: (context, child) {
                              final t = _shake.value;
                              return Transform.rotate(
                                key: const ValueKey('quick-match-icon-motion'),
                                angle: math.sin(t * math.pi * 8) * 0.2 * (1 - t),
                                child: Transform.scale(scale: 1 + math.sin(t * math.pi) * 0.08, child: child),
                              );
                            },
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.blue,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.blue.withValues(alpha: 0.24),
                                    blurRadius: 7,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: SizedBox.square(
                                dimension: 20,
                                child: ClipRect(
                                  child: AnimatedSwitcher(
                                    duration: _running ? const Duration(milliseconds: 300) : Duration.zero,
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    transitionBuilder: (child, animation) => FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(0, 0.5),
                                          end: Offset.zero,
                                        ).animate(animation),
                                        child: ScaleTransition(
                                          scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
                                          child: child,
                                        ),
                                      ),
                                    ),
                                    child: LucideIcon(glyph, key: ValueKey(glyph), size: 20, color: AppColors.white),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FText(
                              widget.label,
                              style: _style,
                              color: AppColors.blue,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
