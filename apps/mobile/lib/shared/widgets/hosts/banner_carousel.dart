import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/art/decor.dart';
import 'package:dilki_mobile/shared/widgets/art/gem.dart';
import 'package:dilki_mobile/shared/widgets/art/prize_wheel.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// What fills a banner's blob: the server's picture, gems (a diamond offer) or a small prize
/// wheel (Spin & win).
enum BannerArt { picture, offer, spin }

/// One server banner: copy and picture come from the API.
class BannerSlide {
  const BannerSlide({
    required this.title,
    required this.body,
    required this.cta,
    required this.image,
    this.art = BannerArt.picture,
  });

  final String title;
  final String body;
  final String cta;
  final ImageProvider? image;
  final BannerArt art;
}

/// Banner carousel of 13 (`home_banner()` of the design generator): 342 x 140 frosted cards
/// with a Blue Tint wash, the picture in a soft blob on the right, and page dots 16 px below.
/// Auto-advances every 4 s (not with reduce motion).
class BannerCarousel extends StatefulWidget {
  const BannerCarousel({super.key, required this.slides, required this.onTap});

  final List<BannerSlide> slides;
  final ValueChanged<int> onTap;

  static const height = 160.0;

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  final _pages = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _timer = null;
    if (!MediaQuery.disableAnimationsOf(context) && widget.slides.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!_pages.hasClients) return;
        final next = (_index + 1) % widget.slides.length;
        unawaited(_pages.animateToPage(next, duration: const Duration(milliseconds: 350), curve: Curves.easeOut));
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.slides.length;
    return SizedBox(
      height: BannerCarousel.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 140,
            child: PageView.builder(
              controller: _pages,
              clipBehavior: Clip.none,
              itemCount: n,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _BannerCard(slide: widget.slides[i], onTap: () => widget.onTap(i)),
              ),
            ),
          ),
          if (n > 1)
            Positioned(
              left: 0,
              right: 0,
              top: 152,
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < n; i++)
                      Padding(
                        padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                        child: SizedBox.square(
                          dimension: 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: i == _index ? AppColors.blue : AppColors.border,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The card width of the frame (390 - 2 * 24); the picture keeps its distance to the right edge.
const _designWidth = 342.0;

/// The blob the picture sits in, in the coordinates of a 342 wide card (generator path shifted
/// by x 24); [_blobIn] moves it with the card's right edge.
Path _blob() => Path()
  ..moveTo(238, 22)
  ..cubicTo(268, 2, 320, 14, 328, 52)
  ..cubicTo(338, 96, 312, 132, 272, 130)
  ..cubicTo(234, 128, 212, 100, 214, 70)
  ..cubicTo(216, 46, 222, 32, 238, 22)
  ..close();

Path _blobIn(Size card) => _blob().shift(Offset(card.width - _designWidth, 0));

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.slide, required this.onTap});

  final BannerSlide slide;
  final VoidCallback onTap;

  static const _cta = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 18);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${slide.title}. ${slide.body}',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: const _CardPainter(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: _designWidth - 206 - 140,
                top: 0,
                width: 140,
                height: 140,
                child: ClipPath(
                  clipper: const _BlobClipper(),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ColoredBox(
                          color: slide.art == BannerArt.picture ? AppColors.coralTint : AppColors.blueTint,
                        ),
                      ),
                      if (slide.art == BannerArt.offer) const Positioned.fill(child: _OfferArt()),
                      if (slide.art == BannerArt.spin) const Positioned.fill(child: _SpinArt()),
                      if (slide.art == BannerArt.picture && slide.image != null)
                        Positioned(
                          left: 2,
                          top: 0,
                          width: 136,
                          height: 136,
                          child: Image(
                            image: slide.image!,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                right: _designWidth - 220,
                top: 16,
                child: Sparks(color: AppColors.blue, flip: true, scale: 0.7),
              ),
              Positioned(
                left: 20,
                top: 0,
                right: 142,
                child: BaselineBox(
                  baseline: 44,
                  style: AppText.h4,
                  child: FText(
                    slide.title,
                    style: AppText.h4,
                    color: AppColors.navy,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              Positioned(
                left: 20,
                top: 54,
                right: _designWidth - 20 - 180,
                child: FText(slide.body, style: AppText.notice, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
              Positioned(
                left: 20,
                top: 94,
                child: Glass(
                  radius: 16,
                  child: SizedBox(
                    height: 32,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(width: 16),
                        BaselineBox(
                          baseline: 21,
                          style: _cta,
                          child: FText(slide.cta, style: _cta, color: AppColors.navy, maxLines: 1),
                        ),
                        const SizedBox(width: 4),
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: LucideIcon(LucideGlyph.arrowRight, size: 16, color: AppColors.blue),
                        ),
                        const SizedBox(width: 14),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gems heaped in the blob: one large in the middle, smaller ones around it.
class _OfferArt extends StatelessWidget {
  const _OfferArt();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(left: 30, top: 70, child: Transform.rotate(angle: -0.4, child: const GemArt(size: 30, alpha: 0.85))),
      Positioned(left: 92, top: 74, child: Transform.rotate(angle: 0.35, child: const GemArt(size: 28, alpha: 0.85))),
      Positioned(left: 42, top: 22, child: const GemArt(size: 62)),
      Positioned(left: 70, top: 92, child: Transform.rotate(angle: -0.15, child: const GemArt(size: 24, alpha: 0.7))),
    ],
  );
}

/// A small six-segment prize wheel with its pointer, in the blob.
class _SpinArt extends StatelessWidget {
  const _SpinArt();

  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      Positioned(
        left: 30,
        top: 26,
        width: 92,
        height: 92,
        child: CustomPaint(painter: PrizeWheelPainter(labels: [], turns: 0.04)),
      ),
      Positioned(left: 66, top: 16, width: 20, height: 26, child: CustomPaint(painter: WheelPointerPainter())),
    ],
  );
}

class _BlobClipper extends CustomClipper<Path> {
  const _BlobClipper();

  @override
  Path getClip(Size size) => _blob().shift(const Offset(-206, 0));

  @override
  bool shouldReclip(_BlobClipper old) => false;
}

class _CardPainter extends CustomPainter {
  const _CardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Offset.zero & size, 24);
    paintGlass(canvas, rr);
    canvas.drawRRect(rr, Paint()..color = AppColors.blueTint.withValues(alpha: 0.65));
    const blur = MaskFilter.blur(BlurStyle.normal, AppShadows.blurMd);
    canvas.drawPath(
      _blobIn(size).shift(const Offset(4, 4)),
      Paint()
        ..color = AppColors.blue.withValues(alpha: 0.18)
        ..maskFilter = blur,
    );
    canvas.drawPath(
      _blobIn(size),
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.7)
        ..maskFilter = blur,
    );
  }

  @override
  bool shouldRepaint(_CardPainter old) => false;
}
