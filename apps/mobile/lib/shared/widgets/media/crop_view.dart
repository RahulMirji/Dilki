import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';

import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Decodes a picked photo for [CropView].
Future<ui.Image> decodePhoto(Uint8List bytes, {int maxDimension = 4096}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    if (descriptor.width * descriptor.height > 20000000) {
      throw const UnexpectedFailure('photo exceeds pixel limit');
    }
    final scale = math.min(1.0, maxDimension / math.max(descriptor.width, descriptor.height));
    codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (descriptor.width * scale).round()),
      targetHeight: math.max(1, (descriptor.height * scale).round()),
    );
    return (await codec.getNextFrame()).image;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

/// What the crop screen ended with.
sealed class CropOutcome {
  const CropOutcome();
}

/// "Use photo": the square JPEG of the crop window.
class CropUsed extends CropOutcome {
  const CropUsed(this.jpeg);

  final Uint8List jpeg;
}

/// "Choose another": pick a new photo from the gallery.
class CropChooseAnother extends CropOutcome {
  const CropChooseAnother();
}

/// The crop could not be turned into a JPEG within the size limit.
class CropFailed extends CropOutcome {
  const CropFailed();
}

/// Opens the crop screen (06 Crop, reused by 40.1 and 26) for [image]. Resolves to the outcome,
/// or null when the person closed it (discard). The JPEG is square, at most [maxDimension] px and
/// [maxBytes] bytes.
Future<CropOutcome?> pushCropScreen(
  BuildContext context, {
  required ui.Image image,
  required int maxDimension,
  required int maxBytes,
  required CropLabels labels,
}) {
  return Navigator.of(context).push<CropOutcome>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _CropPage(image: image, maxDimension: maxDimension, maxBytes: maxBytes, labels: labels),
    ),
  );
}

/// The copy of the crop screen.
class CropLabels {
  const CropLabels({
    required this.close,
    required this.hint,
    required this.usePhoto,
    required this.chooseAnother,
    required this.area,
  });

  /// Screen-reader label of the close button.
  final String close;

  /// "Pinch and drag to adjust".
  final String hint;
  final String usePhoto;
  final String chooseAnother;

  /// Screen-reader label of the photo area.
  final String area;
}

class _CropPage extends StatefulWidget {
  const _CropPage({required this.image, required this.maxDimension, required this.maxBytes, required this.labels});

  final ui.Image image;
  final int maxDimension;
  final int maxBytes;
  final CropLabels labels;

  @override
  State<_CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<_CropPage> {
  bool _busy = false;

  Future<void> _use(Rect source) async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    try {
      final jpeg = await cropSquareJpeg(
        widget.image,
        source,
        maxDimension: widget.maxDimension,
        maxBytes: widget.maxBytes,
      );
      navigator.pop(CropUsed(jpeg));
    } on Object {
      navigator.pop(const CropFailed());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CropView(
        image: widget.image,
        labels: widget.labels,
        busy: _busy,
        onClose: () => Navigator.of(context).pop(),
        onChooseAnother: () => Navigator.of(context).pop(const CropChooseAnother()),
        onUse: _use,
      ),
    );
  }
}

/// Where the crop screen puts things (`crop_screen()` in the design generator), for a screen of
/// [size] with the system [padding]: the 342 px square window 24 px from each side and 113 px
/// below the status bar, and the photo area 60 px above and below it.
@immutable
class CropGeometry {
  CropGeometry(Size size, EdgeInsets padding)
    : window = Rect.fromLTWH(24, padding.top + 113, size.width - 48, size.width - 48),
      width = size.width;

  final Rect window;
  final double width;

  Rect get area => Rect.fromLTRB(0, window.top - 60, width, window.bottom + 60);

  @override
  bool operator ==(Object other) => other is CropGeometry && other.window == window && other.width == width;

  @override
  int get hashCode => Object.hash(window, width);
}

/// The crop screen: Navy, the photo in its area, Navy 55% outside the square window, the window's
/// 2 px White frame, a dashed circle guide (White 70%, 1.5 px, 6 / 6), thirds (White 30%), the hint
/// under the window, then "Use photo" and "Choose another". Pinch to zoom and drag to move; the
/// photo always covers the window. It opens covering the whole photo area, centered.
class CropView extends StatefulWidget {
  const CropView({
    super.key,
    required this.image,
    required this.labels,
    required this.onClose,
    required this.onChooseAnother,
    required this.onUse,
    this.busy = false,
  });

  final ui.Image image;
  final CropLabels labels;
  final VoidCallback onClose;
  final VoidCallback onChooseAnother;

  /// The window in image pixels.
  final ValueChanged<Rect> onUse;

  /// The JPEG is being made: "Use photo" shows its spinner.
  final bool busy;

  /// How far in the photo can be zoomed, from the smallest size that covers the window.
  static const double maxZoom = 5;

  @override
  State<CropView> createState() => _CropViewState();
}

class _CropViewState extends State<CropView> {
  CropGeometry? _geometry;
  double _scale = 1;
  Offset _offset = Offset.zero;
  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  Size get _imageSize => Size(widget.image.width.toDouble(), widget.image.height.toDouble());

  double _minScale(Rect window) => math.max(window.width / _imageSize.width, window.height / _imageSize.height);

  void _layout(CropGeometry g) {
    if (g == _geometry) return;
    _geometry = g;
    final area = g.area;
    _scale = math.max(area.width / _imageSize.width, area.height / _imageSize.height);
    _offset = _clamp(g.window.center - Offset(_imageSize.width * _scale / 2, _imageSize.height * _scale / 2), _scale);
  }

  Offset _clamp(Offset o, double scale) {
    final w = _geometry!.window;
    return Offset(
      o.dx.clamp(w.right - _imageSize.width * scale, w.left),
      o.dy.clamp(w.bottom - _imageSize.height * scale, w.top),
    );
  }

  void _onScaleStart(ScaleStartDetails d) {
    _startScale = _scale;
    _startOffset = _offset;
    _startFocal = d.localFocalPoint + _geometry!.area.topLeft;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final window = _geometry!.window;
    final min = _minScale(window);
    final scale = (_startScale * d.scale).clamp(min, min * CropView.maxZoom);
    final focal = d.localFocalPoint + _geometry!.area.topLeft;
    // Keep the photo point that was under the fingers at the start under them now.
    final anchor = (_startFocal - _startOffset) / _startScale;
    setState(() {
      _scale = scale;
      _offset = _clamp(focal - anchor * scale, scale);
    });
  }

  Rect get _source {
    final w = _geometry!.window;
    return Rect.fromLTWH(
      (w.left - _offset.dx) / _scale,
      (w.top - _offset.dy) / _scale,
      w.width / _scale,
      w.height / _scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final g = CropGeometry(mq.size, mq.padding);
    _layout(g);
    final hintTop = g.window.bottom + 32 - AppText.notice.baselineInLine;
    return ColoredBox(
      color: AppColors.navy,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _CropPainter(image: widget.image, scale: _scale, offset: _offset, area: g.area, window: g.window),
          ),
          Positioned.fromRect(
            rect: g.area,
            child: Semantics(
              image: true,
              label: widget.labels.area,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: widget.busy ? null : _onScaleStart,
                onScaleUpdate: widget.busy ? null : _onScaleUpdate,
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: hintTop,
            child: IgnorePointer(
              child: FText(widget.labels.hint, style: AppText.notice, color: AppColors.white, align: TextAlign.center),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: mq.padding.top,
            child: DilkiTopBar(
              leading: TopBarButton(
                glyph: LucideGlyph.x,
                onDark: true,
                onTap: widget.busy ? null : widget.onClose,
                semanticLabel: widget.labels.close,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ActionArea(
              children: [
                DilkiButton(
                  label: widget.labels.usePhoto,
                  loading: widget.busy,
                  onPressed: () => widget.onUse(_source),
                ),
                DilkiButton(
                  label: widget.labels.chooseAnother,
                  kind: DilkiButtonKind.ghostWhite,
                  onPressed: widget.busy ? null : widget.onChooseAnother,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CropPainter extends CustomPainter {
  _CropPainter({
    required this.image,
    required this.scale,
    required this.offset,
    required this.area,
    required this.window,
  });

  final ui.Image image;
  final double scale;
  final Offset offset;
  final Rect area;
  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(area);
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      offset & Size(image.width * scale, image.height * scale),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();

    // Dim outside the window (even-odd: the area minus the window).
    final dim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(area)
      ..addRect(window);
    canvas.drawPath(dim, Paint()..color = AppColors.navy.withValues(alpha: 0.55));

    canvas.drawRect(
      window,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.white,
    );

    // The circle guide: 6 on, 6 off, from the rightmost point clockwise (as SVG dashes a circle).
    final circle = Path()..addArc(Rect.fromCircle(center: window.center, radius: window.width / 2), 0, math.pi * 2);
    final dashes = Path();
    for (final metric in circle.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12) {
        dashes.addPath(metric.extractPath(d, math.min(d + 6, metric.length)), Offset.zero);
      }
    }
    canvas.drawPath(
      dashes,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.white.withValues(alpha: 0.7),
    );

    final grid = Paint()..color = AppColors.white.withValues(alpha: 0.3);
    final third = window.width / 3;
    for (var i = 1; i <= 2; i++) {
      canvas.drawRect(Rect.fromLTWH(window.left + third * i, window.top, 1, window.height), grid);
      canvas.drawRect(Rect.fromLTWH(window.left, window.top + third * i, window.width, 1), grid);
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.image != image || old.scale != scale || old.offset != offset || old.area != area || old.window != window;
}

/// JPEG qualities tried in turn until the file fits the size limit.
const List<int> _jpegQualities = [90, 80, 70, 60, 50, 40];

/// Renders the [source] square of [image] at most [maxDimension] px wide (never larger than the
/// source pixels) and encodes it as a baseline JPEG of at most [maxBytes] (metadata-free: nothing
/// of the original file is copied). Throws an [AppFailure] when no quality fits.
Future<Uint8List> cropSquareJpeg(
  ui.Image image,
  Rect source, {
  required int maxDimension,
  required int maxBytes,
}) async {
  final n = math.max(1, math.min(maxDimension, source.width.floor()));
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    image,
    source,
    Rect.fromLTWH(0, 0, n.toDouble(), n.toDouble()),
    Paint()..filterQuality = FilterQuality.high,
  );
  final picture = recorder.endRecording();
  final square = await picture.toImage(n, n);
  picture.dispose();
  final data = await square.toByteData(format: ui.ImageByteFormat.rawRgba);
  square.dispose();
  if (data == null) throw const UnexpectedFailure('the crop could not be read back');
  final rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  for (final quality in _jpegQualities) {
    final jpeg = await compute(_encodeJob, (rgba: rgba, width: n, height: n, quality: quality));
    if (jpeg.length <= maxBytes) return jpeg;
  }
  throw const UnexpectedFailure('the crop does not fit the size limit');
}

Uint8List _encodeJob(({Uint8List rgba, int width, int height, int quality}) job) =>
    encodeJpeg(job.rgba, job.width, job.height, quality: job.quality);

/// Re-encodes a picked picture (a PNG screenshot, a HEIC photo...) as a baseline JPEG at most
/// [maxDimension] px on its longer side and at most [maxBytes], drawn on white so transparent
/// pixels do not turn black. Metadata-free, like [cropSquareJpeg]. Upload purposes that take
/// `image/jpeg` need it: the picker hands back PNG as PNG. Throws when the bytes are not a
/// picture or no quality fits.
Future<Uint8List> reencodeJpeg(Uint8List bytes, {required int maxDimension, required int maxBytes}) async {
  final image = await decodePhoto(bytes);
  try {
    final longer = math.max(image.width, image.height);
    final scale = longer <= maxDimension ? 1.0 : maxDimension / longer;
    final w = math.max(1, (image.width * scale).round());
    final h = math.max(1, (image.height * scale).round());
    final target = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawRect(target, Paint()..color = AppColors.white)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        target,
        Paint()..filterQuality = FilterQuality.high,
      );
    final picture = recorder.endRecording();
    final scaled = await picture.toImage(w, h);
    picture.dispose();
    final data = await scaled.toByteData(format: ui.ImageByteFormat.rawRgba);
    scaled.dispose();
    if (data == null) throw const UnexpectedFailure('the picture could not be read back');
    final rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    for (final quality in _jpegQualities) {
      final jpeg = await compute(_encodeJob, (rgba: rgba, width: w, height: h, quality: quality));
      if (jpeg.length <= maxBytes) return jpeg;
    }
    throw const UnexpectedFailure('the picture does not fit the size limit');
  } finally {
    image.dispose();
  }
}

/// The largest centered square of a picked photo as a baseline JPEG at most [maxDimension] px
/// wide and [maxBytes] (the avatar of 06, which has no crop screen). Like [cropSquareJpeg] it is
/// never upscaled and carries no metadata. Throws when the bytes are not a picture or no quality
/// fits.
Future<Uint8List> centerSquareJpeg(Uint8List bytes, {required int maxDimension, required int maxBytes}) async {
  final image = await decodePhoto(bytes);
  try {
    final side = math.min(image.width, image.height).toDouble();
    final source = Rect.fromLTWH((image.width - side) / 2, (image.height - side) / 2, side, side);
    return await cropSquareJpeg(image, source, maxDimension: maxDimension, maxBytes: maxBytes);
  } finally {
    image.dispose();
  }
}

/// Encodes [rgba] ([width] x [height] x 4 bytes, alpha ignored) as a baseline JPEG: JFIF, YCbCr
/// without subsampling, the standard tables of ITU-T T.81 Annex K scaled for [quality] (1 to 100).
/// After the public-domain JPEG encoder of Adobe's as3corelib (ported to JavaScript as jpeg-js).
Uint8List encodeJpeg(Uint8List rgba, int width, int height, {required int quality}) =>
    _JpegWriter(quality.clamp(1, 100)).encode(rgba, width, height);

class _Huffman {
  _Huffman(List<int> counts, List<int> symbols) {
    var code = 0;
    var i = 0;
    for (var length = 1; length <= 16; length++) {
      for (var j = 0; j < counts[length]; j++) {
        codes[symbols[i]] = code;
        lengths[symbols[i]] = length;
        i++;
        code++;
      }
      code <<= 1;
    }
  }

  final codes = Int32List(256);
  final lengths = Int32List(256);
}

class _JpegWriter {
  _JpegWriter(int quality) {
    final sf = quality < 50 ? 5000 ~/ quality : 200 - quality * 2;
    for (var i = 0; i < 64; i++) {
      _yTable[_zigzag[i]] = ((_yQuant[i] * sf + 50) ~/ 100).clamp(1, 255);
      _uvTable[_zigzag[i]] = ((_uvQuant[i] * sf + 50) ~/ 100).clamp(1, 255);
    }
    var k = 0;
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        _fdtblY[k] = 1.0 / (_yTable[_zigzag[k]] * _aasf[row] * _aasf[col] * 8.0);
        _fdtblUV[k] = 1.0 / (_uvTable[_zigzag[k]] * _aasf[row] * _aasf[col] * 8.0);
        k++;
      }
    }
  }

  static const _zigzag = <int>[
    0,
    1,
    5,
    6,
    14,
    15,
    27,
    28,
    2,
    4,
    7,
    13,
    16,
    26,
    29,
    42,
    3,
    8,
    12,
    17,
    25,
    30,
    41,
    43,
    9,
    11,
    18,
    24,
    31,
    40,
    44,
    53, //
    10,
    19,
    23,
    32,
    39,
    45,
    52,
    54,
    20,
    22,
    33,
    38,
    46,
    51,
    55,
    60,
    21,
    34,
    37,
    47,
    50,
    56,
    59,
    61,
    35,
    36,
    48,
    49,
    57,
    58,
    62,
    63,
  ];
  static const _yQuant = <int>[
    16,
    11,
    10,
    16,
    24,
    40,
    51,
    61,
    12,
    12,
    14,
    19,
    26,
    58,
    60,
    55,
    14,
    13,
    16,
    24,
    40,
    57,
    69,
    56,
    14,
    17,
    22,
    29,
    51,
    87,
    80,
    62, //
    18,
    22,
    37,
    56,
    68,
    109,
    103,
    77,
    24,
    35,
    55,
    64,
    81,
    104,
    113,
    92,
    49,
    64,
    78,
    87,
    103,
    121,
    120,
    101,
    72,
    92,
    95,
    98,
    112,
    100,
    103,
    99,
  ];
  static const _uvQuant = <int>[
    17,
    18,
    24,
    47,
    99,
    99,
    99,
    99,
    18,
    21,
    26,
    66,
    99,
    99,
    99,
    99,
    24,
    26,
    56,
    99,
    99,
    99,
    99,
    99,
    47,
    66,
    99,
    99,
    99,
    99,
    99,
    99, //
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
    99,
  ];
  static const _aasf = <double>[1.0, 1.387039845, 1.306562965, 1.175875602, 1.0, 0.785694958, 0.541196100, 0.275899379];

  static const _dcLumCounts = <int>[0, 0, 1, 5, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0];
  static const _dcChromCounts = <int>[0, 0, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0];
  static const _dcSymbols = <int>[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
  static const _acLumCounts = <int>[0, 0, 2, 1, 3, 3, 2, 4, 3, 5, 5, 4, 4, 0, 0, 1, 0x7d];
  static const _acLumSymbols = <int>[
    0x01, 0x02, 0x03, 0x00, 0x04, 0x11, 0x05, 0x12, 0x21, 0x31, 0x41, 0x06, 0x13, 0x51, 0x61, 0x07, //
    0x22, 0x71, 0x14, 0x32, 0x81, 0x91, 0xa1, 0x08, 0x23, 0x42, 0xb1, 0xc1, 0x15, 0x52, 0xd1, 0xf0,
    0x24, 0x33, 0x62, 0x72, 0x82, 0x09, 0x0a, 0x16, 0x17, 0x18, 0x19, 0x1a, 0x25, 0x26, 0x27, 0x28,
    0x29, 0x2a, 0x34, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3a, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49,
    0x4a, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58, 0x59, 0x5a, 0x63, 0x64, 0x65, 0x66, 0x67, 0x68, 0x69,
    0x6a, 0x73, 0x74, 0x75, 0x76, 0x77, 0x78, 0x79, 0x7a, 0x83, 0x84, 0x85, 0x86, 0x87, 0x88, 0x89,
    0x8a, 0x92, 0x93, 0x94, 0x95, 0x96, 0x97, 0x98, 0x99, 0x9a, 0xa2, 0xa3, 0xa4, 0xa5, 0xa6, 0xa7,
    0xa8, 0xa9, 0xaa, 0xb2, 0xb3, 0xb4, 0xb5, 0xb6, 0xb7, 0xb8, 0xb9, 0xba, 0xc2, 0xc3, 0xc4, 0xc5,
    0xc6, 0xc7, 0xc8, 0xc9, 0xca, 0xd2, 0xd3, 0xd4, 0xd5, 0xd6, 0xd7, 0xd8, 0xd9, 0xda, 0xe1, 0xe2,
    0xe3, 0xe4, 0xe5, 0xe6, 0xe7, 0xe8, 0xe9, 0xea, 0xf1, 0xf2, 0xf3, 0xf4, 0xf5, 0xf6, 0xf7, 0xf8,
    0xf9, 0xfa,
  ];
  static const _acChromCounts = <int>[0, 0, 2, 1, 2, 4, 4, 3, 4, 7, 5, 4, 4, 0, 1, 2, 0x77];
  static const _acChromSymbols = <int>[
    0x00, 0x01, 0x02, 0x03, 0x11, 0x04, 0x05, 0x21, 0x31, 0x06, 0x12, 0x41, 0x51, 0x07, 0x61, 0x71, //
    0x13, 0x22, 0x32, 0x81, 0x08, 0x14, 0x42, 0x91, 0xa1, 0xb1, 0xc1, 0x09, 0x23, 0x33, 0x52, 0xf0,
    0x15, 0x62, 0x72, 0xd1, 0x0a, 0x16, 0x24, 0x34, 0xe1, 0x25, 0xf1, 0x17, 0x18, 0x19, 0x1a, 0x26,
    0x27, 0x28, 0x29, 0x2a, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3a, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48,
    0x49, 0x4a, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58, 0x59, 0x5a, 0x63, 0x64, 0x65, 0x66, 0x67, 0x68,
    0x69, 0x6a, 0x73, 0x74, 0x75, 0x76, 0x77, 0x78, 0x79, 0x7a, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87,
    0x88, 0x89, 0x8a, 0x92, 0x93, 0x94, 0x95, 0x96, 0x97, 0x98, 0x99, 0x9a, 0xa2, 0xa3, 0xa4, 0xa5,
    0xa6, 0xa7, 0xa8, 0xa9, 0xaa, 0xb2, 0xb3, 0xb4, 0xb5, 0xb6, 0xb7, 0xb8, 0xb9, 0xba, 0xc2, 0xc3,
    0xc4, 0xc5, 0xc6, 0xc7, 0xc8, 0xc9, 0xca, 0xd2, 0xd3, 0xd4, 0xd5, 0xd6, 0xd7, 0xd8, 0xd9, 0xda,
    0xe2, 0xe3, 0xe4, 0xe5, 0xe6, 0xe7, 0xe8, 0xe9, 0xea, 0xf2, 0xf3, 0xf4, 0xf5, 0xf6, 0xf7, 0xf8,
    0xf9, 0xfa,
  ];

  static final _dcLum = _Huffman(_dcLumCounts, _dcSymbols);
  static final _dcChrom = _Huffman(_dcChromCounts, _dcSymbols);
  static final _acLum = _Huffman(_acLumCounts, _acLumSymbols);
  static final _acChrom = _Huffman(_acChromCounts, _acChromSymbols);

  final _yTable = Int32List(64);
  final _uvTable = Int32List(64);
  final _fdtblY = Float64List(64);
  final _fdtblUV = Float64List(64);
  final _out = BytesBuilder(copy: false);
  final _block = Float64List(64);
  final _zz = Int32List(64);
  int _byte = 0;
  int _bitPos = 7;

  void _u8(int v) => _out.addByte(v & 0xFF);

  void _u16(int v) {
    _u8(v >> 8);
    _u8(v);
  }

  void _bits(int value, int length) {
    for (var p = length - 1; p >= 0; p--) {
      if (value & (1 << p) != 0) _byte |= 1 << _bitPos;
      if (--_bitPos < 0) {
        _u8(_byte);
        if (_byte == 0xFF) _u8(0); // byte stuffing
        _byte = 0;
        _bitPos = 7;
      }
    }
  }

  static int _category(int v) {
    var a = v.abs();
    var c = 0;
    while (a > 0) {
      c++;
      a >>= 1;
    }
    return c;
  }

  void _value(int v, int category) => _bits(v >= 0 ? v : v + (1 << category) - 1, category);

  Uint8List encode(Uint8List rgba, int width, int height) {
    _u16(0xFFD8); // SOI
    // APP0 JFIF 1.1, no units, 1:1, no thumbnail.
    _u16(0xFFE0);
    _u16(16);
    for (final b in const [0x4A, 0x46, 0x49, 0x46, 0, 1, 1, 0]) {
      _u8(b);
    }
    _u16(1);
    _u16(1);
    _u8(0);
    _u8(0);
    // DQT
    _u16(0xFFDB);
    _u16(132);
    _u8(0);
    for (var i = 0; i < 64; i++) {
      _u8(_yTable[i]);
    }
    _u8(1);
    for (var i = 0; i < 64; i++) {
      _u8(_uvTable[i]);
    }
    // SOF0: 8 bit, three components, no subsampling.
    _u16(0xFFC0);
    _u16(17);
    _u8(8);
    _u16(height);
    _u16(width);
    _u8(3);
    for (final (id, table) in const [(1, 0), (2, 1), (3, 1)]) {
      _u8(id);
      _u8(0x11);
      _u8(table);
    }
    // DHT
    _u16(0xFFC4);
    _u16(0x01A2);
    for (final (cls, counts, symbols) in const [
      (0x00, _dcLumCounts, _dcSymbols),
      (0x10, _acLumCounts, _acLumSymbols),
      (0x01, _dcChromCounts, _dcSymbols),
      (0x11, _acChromCounts, _acChromSymbols),
    ]) {
      _u8(cls);
      for (var i = 1; i <= 16; i++) {
        _u8(counts[i]);
      }
      for (final s in symbols) {
        _u8(s);
      }
    }
    // SOS
    _u16(0xFFDA);
    _u16(12);
    _u8(3);
    for (final (id, tables) in const [(1, 0x00), (2, 0x11), (3, 0x11)]) {
      _u8(id);
      _u8(tables);
    }
    _u8(0);
    _u8(0x3F);
    _u8(0);

    final y = Float64List(64);
    final u = Float64List(64);
    final v = Float64List(64);
    var dcY = 0;
    var dcU = 0;
    var dcV = 0;
    for (var by = 0; by < height; by += 8) {
      for (var bx = 0; bx < width; bx += 8) {
        for (var pos = 0; pos < 64; pos++) {
          final px = math.min(bx + (pos & 7), width - 1);
          final py = math.min(by + (pos >> 3), height - 1);
          final i = (py * width + px) * 4;
          final r = rgba[i];
          final g = rgba[i + 1];
          final b = rgba[i + 2];
          y[pos] = 0.299 * r + 0.587 * g + 0.114 * b - 128;
          u[pos] = -0.16874 * r - 0.33126 * g + 0.5 * b;
          v[pos] = 0.5 * r - 0.41869 * g - 0.08131 * b;
        }
        dcY = _block8(y, _fdtblY, dcY, _dcLum, _acLum);
        dcU = _block8(u, _fdtblUV, dcU, _dcChrom, _acChrom);
        dcV = _block8(v, _fdtblUV, dcV, _dcChrom, _acChrom);
      }
    }
    // Pad the last byte with ones, then EOI.
    if (_bitPos >= 0 && _bitPos < 7) _bits((1 << (_bitPos + 1)) - 1, _bitPos + 1);
    _u16(0xFFD9);
    return _out.takeBytes();
  }

  /// DCT, quantization and Huffman coding of one 8 x 8 block. Returns its DC value.
  int _block8(Float64List data, Float64List fdtbl, int previousDc, _Huffman dc, _Huffman ac) {
    final d = _block..setAll(0, data);
    _fdct(d);
    for (var i = 0; i < 64; i++) {
      final q = d[i] * fdtbl[i];
      _zz[_zigzag[i]] = q > 0 ? (q + 0.5).toInt() : (q - 0.5).toInt();
    }
    final diff = _zz[0] - previousDc;
    if (diff == 0) {
      _bits(dc.codes[0], dc.lengths[0]);
    } else {
      final cat = _category(diff);
      _bits(dc.codes[cat], dc.lengths[cat]);
      _value(diff, cat);
    }
    var end = 63;
    while (end > 0 && _zz[end] == 0) {
      end--;
    }
    if (end == 0) {
      _bits(ac.codes[0x00], ac.lengths[0x00]);
      return _zz[0];
    }
    var i = 1;
    while (i <= end) {
      final start = i;
      while (_zz[i] == 0 && i <= end) {
        i++;
      }
      var zeros = i - start;
      if (zeros >= 16) {
        for (var m = 0; m < zeros >> 4; m++) {
          _bits(ac.codes[0xF0], ac.lengths[0xF0]);
        }
        zeros &= 0xF;
      }
      final cat = _category(_zz[i]);
      final symbol = (zeros << 4) + cat;
      _bits(ac.codes[symbol], ac.lengths[symbol]);
      _value(_zz[i], cat);
      i++;
    }
    if (end != 63) _bits(ac.codes[0x00], ac.lengths[0x00]);
    return _zz[0];
  }

  /// The AAN forward DCT, rows then columns, in place (scaled; [fdtbl] removes the scale).
  static void _fdct(Float64List d) {
    for (var pass = 0; pass < 2; pass++) {
      final step = pass == 0 ? 1 : 8;
      final next = pass == 0 ? 8 : 1;
      for (var k = 0, o = 0; k < 8; k++, o += next) {
        final d0 = d[o], d1 = d[o + step], d2 = d[o + 2 * step], d3 = d[o + 3 * step];
        final d4 = d[o + 4 * step], d5 = d[o + 5 * step], d6 = d[o + 6 * step], d7 = d[o + 7 * step];
        final tmp0 = d0 + d7, tmp7 = d0 - d7, tmp1 = d1 + d6, tmp6 = d1 - d6;
        final tmp2 = d2 + d5, tmp5 = d2 - d5, tmp3 = d3 + d4, tmp4 = d3 - d4;
        // Even part.
        final tmp10 = tmp0 + tmp3, tmp13 = tmp0 - tmp3, tmp11 = tmp1 + tmp2, tmp12 = tmp1 - tmp2;
        d[o] = tmp10 + tmp11;
        d[o + 4 * step] = tmp10 - tmp11;
        final z1 = (tmp12 + tmp13) * 0.707106781;
        d[o + 2 * step] = tmp13 + z1;
        d[o + 6 * step] = tmp13 - z1;
        // Odd part.
        final t10 = tmp4 + tmp5, t11 = tmp5 + tmp6, t12 = tmp6 + tmp7;
        final z5 = (t10 - t12) * 0.382683433;
        final z2 = 0.541196100 * t10 + z5;
        final z4 = 1.306562965 * t12 + z5;
        final z3 = t11 * 0.707106781;
        final z11 = tmp7 + z3, z13 = tmp7 - z3;
        d[o + 5 * step] = z13 + z2;
        d[o + 3 * step] = z13 - z2;
        d[o + step] = z11 + z4;
        d[o + 7 * step] = z11 - z4;
      }
    }
  }
}
