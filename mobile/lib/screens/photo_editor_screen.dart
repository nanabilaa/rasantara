import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme.dart';

class PhotoEditorScreen extends StatefulWidget {
  const PhotoEditorScreen({
    super.key,
    required this.initialBytes,
    this.title = 'Edit Foto Makanan',
  });

  final Uint8List initialBytes;
  final String title;

  @override
  State<PhotoEditorScreen> createState() => _PhotoEditorScreenState();
}

enum _EditorTab { crop, transform, filter }

class _FilterPreset {
  const _FilterPreset(this.name, this.matrix);

  final String name;
  final List<double>? matrix;
}

const _filterPresets = <_FilterPreset>[
  _FilterPreset('Asli', null),
  _FilterPreset('Hangat', [
    1.12, 0.04, 0.0, 0, 8,
    0.0, 1.04, 0.0, 0, 4,
    0.0, 0.0, 0.88, 0, 0,
    0.0, 0.0, 0.0, 1, 0,
  ]),
  _FilterPreset('Segar', [
    0.94, 0.0, 0.04, 0, 0,
    0.0, 1.04, 0.04, 0, 4,
    0.02, 0.04, 1.12, 0, 8,
    0.0, 0.0, 0.0, 1, 0,
  ]),
  _FilterPreset('Klasik', [
    0.95, 0.18, 0.08, 0, 6,
    0.10, 0.88, 0.08, 0, 4,
    0.05, 0.10, 0.72, 0, 0,
    0.0, 0.0, 0.0, 1, 0,
  ]),
  _FilterPreset('Kontras', [
    1.22, 0.0, 0.0, 0, -18,
    0.0, 1.22, 0.0, 0, -18,
    0.0, 0.0, 1.22, 0, -18,
    0.0, 0.0, 0.0, 1, 0,
  ]),
  _FilterPreset('B&W', [
    0.299, 0.587, 0.114, 0, 0,
    0.299, 0.587, 0.114, 0, 0,
    0.299, 0.587, 0.114, 0, 0,
    0.0, 0.0, 0.0, 1, 0,
  ]),
];

class _PhotoEditorScreenState extends State<PhotoEditorScreen> {
  ui.Image? _decodedImage;
  bool _isDecoding = true;
  bool _isExporting = false;
  String? _decodeError;

  _EditorTab _activeTab = _EditorTab.crop;
  int _quarterTurns = 0;
  bool _flipHorizontal = false;
  int _filterIndex = 0;
  double _brightness = 0.0; // -0.3 .. +0.3
  double? _aspectRatio; // null = free
  Rect _cropRect = const Rect.fromLTWH(0, 0, 1, 1);

  @override
  void initState() {
    super.initState();
    _decodeSource();
  }

  @override
  void dispose() {
    _decodedImage?.dispose();
    super.dispose();
  }

  Future<void> _decodeSource() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.initialBytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() {
        _decodedImage = frame.image;
        _isDecoding = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _decodeError = 'Gagal memuat gambar: $e';
        _isDecoding = false;
      });
    }
  }

  Size get _transformedSize {
    final img = _decodedImage;
    if (img == null) return const Size(1, 1);
    final w = img.width.toDouble();
    final h = img.height.toDouble();
    return _quarterTurns.isOdd ? Size(h, w) : Size(w, h);
  }

  List<double>? _combinedColorMatrix() {
    final preset = _filterPresets[_filterIndex].matrix;
    final bOffset = _brightness * 255.0;
    if (preset == null && bOffset.abs() < 0.5) return null;

    final base = preset != null
        ? List<double>.from(preset)
        : <double>[
            1, 0, 0, 0, 0,
            0, 1, 0, 0, 0,
            0, 0, 1, 0, 0,
            0, 0, 0, 1, 0,
          ];
    base[4] += bOffset;
    base[9] += bOffset;
    base[14] += bOffset;
    return base;
  }

  void _rotate(int delta) {
    setState(() {
      _quarterTurns = (_quarterTurns + delta) % 4;
      if (_quarterTurns < 0) _quarterTurns += 4;
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
      if (_aspectRatio != null) {
        _applyAspectRatio(_aspectRatio);
      }
    });
  }

  void _resetAll() {
    setState(() {
      _quarterTurns = 0;
      _flipHorizontal = false;
      _filterIndex = 0;
      _brightness = 0.0;
      _aspectRatio = null;
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
    });
  }

  void _applyAspectRatio(double? ratio) {
    setState(() {
      _aspectRatio = ratio;
      if (ratio == null) return;

      final size = _transformedSize;
      final imgRatio = size.width / size.height;

      // Normalized crop width/height such that (w * size.width) / (h * size.height) == ratio
      // => w / h = ratio / imgRatio
      double w = 1.0;
      double h = 1.0;
      final targetNormRatio = ratio / imgRatio;
      if (targetNormRatio >= 1.0) {
        w = 1.0;
        h = (1.0 / targetNormRatio).clamp(0.15, 1.0);
      } else {
        h = 1.0;
        w = targetNormRatio.clamp(0.15, 1.0);
      }
      _cropRect = Rect.fromLTWH((1.0 - w) / 2, (1.0 - h) / 2, w, h);
    });
  }

  Future<void> _exportAndPop() async {
    final img = _decodedImage;
    if (img == null || _isExporting) return;

    setState(() => _isExporting = true);
    try {
      final tSize = _transformedSize;
      final cropX = _cropRect.left * tSize.width;
      final cropY = _cropRect.top * tSize.height;
      final cropW = (_cropRect.width * tSize.width).clamp(1.0, tSize.width);
      final cropH = (_cropRect.height * tSize.height).clamp(1.0, tSize.height);

      const maxDim = 1600.0;
      final longest = math.max(cropW, cropH);
      final scale = longest > maxDim ? maxDim / longest : 1.0;
      final outW = (cropW * scale).round().clamp(1, 1600);
      final outH = (cropH * scale).round().clamp(1, 1600);

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(
        recorder,
        Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
      );

      canvas.scale(scale, scale);
      canvas.translate(-cropX, -cropY);
      canvas.translate(tSize.width / 2, tSize.height / 2);
      if (_flipHorizontal) {
        canvas.scale(-1, 1);
      }
      canvas.rotate(_quarterTurns * math.pi / 2);
      canvas.translate(-img.width / 2, -img.height / 2);

      final paint = Paint()..filterQuality = FilterQuality.high;
      final matrix = _combinedColorMatrix();
      if (matrix != null) {
        paint.colorFilter = ColorFilter.matrix(matrix);
      }
      canvas.drawImage(img, Offset.zero, paint);

      final picture = recorder.endRecording();
      final outImage = await picture.toImage(outW, outH);
      picture.dispose();

      final byteData =
          await outImage.toByteData(format: ui.ImageByteFormat.png);
      outImage.dispose();

      if (byteData == null) {
        throw Exception('Gagal mengonversi hasil edit gambar');
      }

      if (!mounted) return;
      Navigator.of(context).pop(byteData.buffer.asUint8List());
    } catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan editan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101820),
      appBar: AppBar(
        backgroundColor: const Color(0xFF101820),
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isDecoding || _isExporting ? null : _resetAll,
            child: const Text(
              'Reset',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton(
              onPressed:
                  _isDecoding || _isExporting || _decodedImage == null
                      ? null
                      : _exportAndPop,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isExporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Terapkan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
      body: _isDecoding
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : _decodeError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _decodeError!,
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: _buildPreviewCanvas(),
                        ),
                      ),
                    ),
                    _buildControlsPanel(),
                  ],
                ),
    );
  }

  Widget _buildPreviewCanvas() {
    final img = _decodedImage!;
    final tSize = _transformedSize;
    final matrix = _combinedColorMatrix();

    return LayoutBuilder(
      builder: (context, constraints) {
        final fitScale = math.min(
          constraints.maxWidth / tSize.width,
          constraints.maxHeight / tSize.height,
        );
        final displayW = tSize.width * fitScale;
        final displayH = tSize.height * fitScale;

        return SizedBox(
          width: displayW,
          height: displayH,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PreviewImagePainter(
                    image: img,
                    quarterTurns: _quarterTurns,
                    flipHorizontal: _flipHorizontal,
                    colorMatrix: matrix,
                  ),
                ),
              ),
              Positioned.fill(
                child: _CropOverlay(
                  cropRect: _cropRect,
                  showHandles: _activeTab == _EditorTab.crop,
                  aspectRatio: _aspectRatio,
                  canvasSize: Size(displayW, displayH),
                  imageSize: tSize,
                  onChanged: (next) => setState(() => _cropRect = next),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildControlsPanel() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF18232E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_activeTab == _EditorTab.crop) _buildCropControls(),
          if (_activeTab == _EditorTab.transform) _buildTransformControls(),
          if (_activeTab == _EditorTab.filter) _buildFilterControls(),
          const SizedBox(height: 12),
          Row(
            children: [
              _tabButton(
                icon: Icons.crop_rounded,
                label: 'Potong',
                tab: _EditorTab.crop,
              ),
              _tabButton(
                icon: Icons.rotate_90_degrees_cw_rounded,
                label: 'Putar',
                tab: _EditorTab.transform,
              ),
              _tabButton(
                icon: Icons.auto_awesome_rounded,
                label: 'Filter',
                tab: _EditorTab.filter,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabButton({
    required IconData icon,
    required String label,
    required _EditorTab tab,
  }) {
    final selected = _activeTab == tab;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _activeTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? AppColors.accent : Colors.white70,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.accent : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCropControls() {
    const ratios = <(String, double?)>[
      ('Bebas', null),
      ('1:1', 1.0),
      ('4:3', 4 / 3),
      ('16:9', 16 / 9),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ratios.map((item) {
          final isSelected = _aspectRatio == item.$2;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(item.$1),
              selected: isSelected,
              onSelected: (_) => _applyAspectRatio(item.$2),
              backgroundColor: const Color(0xFF233240),
              selectedColor: AppColors.accent,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              side: BorderSide.none,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTransformControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _actionIconButton(
          icon: Icons.rotate_left_rounded,
          label: 'Putar Kiri',
          onTap: () => _rotate(-1),
        ),
        _actionIconButton(
          icon: Icons.rotate_right_rounded,
          label: 'Putar Kanan',
          onTap: () => _rotate(1),
        ),
        _actionIconButton(
          icon: Icons.flip_rounded,
          label: 'Balik',
          active: _flipHorizontal,
          onTap: () => setState(() => _flipHorizontal = !_flipHorizontal),
        ),
      ],
    );
  }

  Widget _actionIconButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: active ? AppColors.accent : Colors.white,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? AppColors.accent : Colors.white70,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(Icons.wb_sunny_outlined, color: Colors.white70, size: 18),
            Expanded(
              child: Slider(
                value: _brightness,
                min: -0.3,
                max: 0.3,
                activeColor: AppColors.accent,
                inactiveColor: Colors.white24,
                onChanged: (v) => setState(() => _brightness = v),
              ),
            ),
            SizedBox(
              width: 36,
              child: Text(
                '${(_brightness * 100).round()}',
                textAlign: TextAlign.right,
                style: const TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_filterPresets.length, (i) {
              final selected = _filterIndex == i;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(_filterPresets[i].name),
                  selected: selected,
                  onSelected: (_) => setState(() => _filterIndex = i),
                  backgroundColor: const Color(0xFF233240),
                  selectedColor: AppColors.accent,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  side: BorderSide.none,
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _PreviewImagePainter extends CustomPainter {
  const _PreviewImagePainter({
    required this.image,
    required this.quarterTurns,
    required this.flipHorizontal,
    required this.colorMatrix,
  });

  final ui.Image image;
  final int quarterTurns;
  final bool flipHorizontal;
  final List<double>? colorMatrix;

  @override
  void paint(Canvas canvas, Size size) {
    final tW = quarterTurns.isOdd
        ? image.height.toDouble()
        : image.width.toDouble();
    final tH = quarterTurns.isOdd
        ? image.width.toDouble()
        : image.height.toDouble();
    final scale = math.min(size.width / tW, size.height / tH);

    canvas.save();
    canvas.scale(scale, scale);
    canvas.translate(tW / 2, tH / 2);
    if (flipHorizontal) {
      canvas.scale(-1, 1);
    }
    canvas.rotate(quarterTurns * math.pi / 2);
    canvas.translate(-image.width / 2, -image.height / 2);

    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (colorMatrix != null) {
      paint.colorFilter = ColorFilter.matrix(colorMatrix!);
    }
    canvas.drawImage(image, Offset.zero, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PreviewImagePainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.quarterTurns != quarterTurns ||
        oldDelegate.flipHorizontal != flipHorizontal ||
        oldDelegate.colorMatrix != colorMatrix;
  }
}

enum _DragHandle { none, move, topLeft, topRight, bottomLeft, bottomRight }

class _CropOverlay extends StatefulWidget {
  const _CropOverlay({
    required this.cropRect,
    required this.showHandles,
    required this.aspectRatio,
    required this.canvasSize,
    required this.imageSize,
    required this.onChanged,
  });

  final Rect cropRect;
  final bool showHandles;
  final double? aspectRatio;
  final Size canvasSize;
  final Size imageSize;
  final ValueChanged<Rect> onChanged;

  @override
  State<_CropOverlay> createState() => _CropOverlayState();
}

class _CropOverlayState extends State<_CropOverlay> {
  _DragHandle _activeHandle = _DragHandle.none;
  Rect _startRect = Rect.zero;
  Offset _startPos = Offset.zero;

  static const double _minFraction = 0.15;

  void _onPanStart(DragStartDetails details) {
    if (!widget.showHandles) return;
    final pos = details.localPosition;
    final w = widget.canvasSize.width;
    final h = widget.canvasSize.height;
    final pixelRect = Rect.fromLTRB(
      widget.cropRect.left * w,
      widget.cropRect.top * h,
      widget.cropRect.right * w,
      widget.cropRect.bottom * h,
    );

    const hitRadius = 28.0;
    if ((pos - pixelRect.topLeft).distance <= hitRadius) {
      _activeHandle = _DragHandle.topLeft;
    } else if ((pos - pixelRect.topRight).distance <= hitRadius) {
      _activeHandle = _DragHandle.topRight;
    } else if ((pos - pixelRect.bottomLeft).distance <= hitRadius) {
      _activeHandle = _DragHandle.bottomLeft;
    } else if ((pos - pixelRect.bottomRight).distance <= hitRadius) {
      _activeHandle = _DragHandle.bottomRight;
    } else if (pixelRect.contains(pos)) {
      _activeHandle = _DragHandle.move;
    } else {
      _activeHandle = _DragHandle.none;
    }

    _startRect = widget.cropRect;
    _startPos = pos;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_activeHandle == _DragHandle.none) return;
    final dx = (details.localPosition.dx - _startPos.dx) /
        widget.canvasSize.width;
    final dy = (details.localPosition.dy - _startPos.dy) /
        widget.canvasSize.height;

    if (_activeHandle == _DragHandle.move) {
      final newLeft =
          (_startRect.left + dx).clamp(0.0, 1.0 - _startRect.width);
      final newTop =
          (_startRect.top + dy).clamp(0.0, 1.0 - _startRect.height);
      widget.onChanged(
        Rect.fromLTWH(newLeft, newTop, _startRect.width, _startRect.height),
      );
      return;
    }

    double left = _startRect.left;
    double top = _startRect.top;
    double right = _startRect.right;
    double bottom = _startRect.bottom;

    switch (_activeHandle) {
      case _DragHandle.topLeft:
        left = (left + dx).clamp(0.0, right - _minFraction);
        top = (top + dy).clamp(0.0, bottom - _minFraction);
      case _DragHandle.topRight:
        right = (right + dx).clamp(left + _minFraction, 1.0);
        top = (top + dy).clamp(0.0, bottom - _minFraction);
      case _DragHandle.bottomLeft:
        left = (left + dx).clamp(0.0, right - _minFraction);
        bottom = (bottom + dy).clamp(top + _minFraction, 1.0);
      case _DragHandle.bottomRight:
        right = (right + dx).clamp(left + _minFraction, 1.0);
        bottom = (bottom + dy).clamp(top + _minFraction, 1.0);
      case _DragHandle.move:
      case _DragHandle.none:
        break;
    }

    if (widget.aspectRatio != null) {
      final imgRatio = widget.imageSize.width / widget.imageSize.height;
      final normRatio = widget.aspectRatio! / imgRatio;
      final w = right - left;
      var h = w / normRatio;

      if (_activeHandle == _DragHandle.topLeft ||
          _activeHandle == _DragHandle.topRight) {
        if (bottom - h < 0) {
          h = bottom;
          final adjustedW = h * normRatio;
          if (_activeHandle == _DragHandle.topLeft) {
            left = right - adjustedW;
          } else {
            right = left + adjustedW;
          }
        }
        top = bottom - h;
      } else {
        if (top + h > 1.0) {
          h = 1.0 - top;
          final adjustedW = h * normRatio;
          if (_activeHandle == _DragHandle.bottomLeft) {
            left = right - adjustedW;
          } else {
            right = left + adjustedW;
          }
        }
        bottom = top + h;
      }
    }

    widget.onChanged(Rect.fromLTRB(
      left.clamp(0.0, 1.0 - _minFraction),
      top.clamp(0.0, 1.0 - _minFraction),
      right.clamp(_minFraction, 1.0),
      bottom.clamp(_minFraction, 1.0),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      child: CustomPaint(
        painter: _CropMaskPainter(
          cropRect: widget.cropRect,
          showHandles: widget.showHandles,
        ),
      ),
    );
  }
}

class _CropMaskPainter extends CustomPainter {
  const _CropMaskPainter({
    required this.cropRect,
    required this.showHandles,
  });

  final Rect cropRect;
  final bool showHandles;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(
      cropRect.left * size.width,
      cropRect.top * size.height,
      cropRect.right * size.width,
      cropRect.bottom * size.height,
    );

    final maskPath = Path()
      ..addRect(Offset.zero & size)
      ..addRect(rect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      maskPath,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    canvas.drawRect(
      rect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    if (!showHandles) return;

    // Rule-of-thirds grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 0.8;
    for (var i = 1; i <= 2; i++) {
      final x = rect.left + rect.width * (i / 3);
      final y = rect.top + rect.height * (i / 3);
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), gridPaint);
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), gridPaint);
    }

    // Corner handles
    final handlePaint = Paint()..color = AppColors.accent;
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      canvas.drawCircle(corner, 7, handlePaint);
      canvas.drawCircle(
        corner,
        7,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CropMaskPainter oldDelegate) {
    return oldDelegate.cropRect != cropRect ||
        oldDelegate.showHandles != showHandles;
  }
}
