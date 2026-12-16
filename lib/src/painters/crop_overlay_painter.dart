import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../enums/crop_overlay_type.dart';

/// Custom painter for crop overlay
class CropOverlayPainter extends CustomPainter {
  final CropOverlayType overlayType;
  final double aspectRatio;
  final Color overlayColor;
  final Color borderColor;
  final Color gridColor;
  final bool showGrid;
  final double gridLineThickness;
  final double borderWidth;

  /// Rectangle (in canvas coordinates) occupied by the displayed image.
  ///
  /// When null, the whole canvas is used. Passing the letterboxed image area
  /// keeps the crop frame over the actual pixels instead of the black bars.
  final Rect? contentRect;

  CropOverlayPainter({
    required this.overlayType,
    required this.aspectRatio,
    required this.overlayColor,
    this.borderColor = Colors.white,
    this.gridColor = Colors.white54,
    this.showGrid = true,
    this.gridLineThickness = 1.0,
    this.borderWidth = 2.0,
    this.contentRect,
  });

  /// Computes the crop rectangle for [aspectRatio], centred inside
  /// [contentRect] (or the full [size] when [contentRect] is null).
  static Rect calculateCropRect(
    Size size,
    double aspectRatio, {
    Rect? contentRect,
  }) {
    final Rect bounds = contentRect ?? (Offset.zero & size);
    double cropWidth, cropHeight;

    if (aspectRatio == 0) {
      // Free aspect ratio
      cropWidth = bounds.width * 0.8;
      cropHeight = bounds.height * 0.8;
    } else if (aspectRatio >= 1) {
      // Landscape or square
      cropWidth = bounds.width * 0.8;
      cropHeight = cropWidth / aspectRatio;
      if (cropHeight > bounds.height * 0.8) {
        cropHeight = bounds.height * 0.8;
        cropWidth = cropHeight * aspectRatio;
      }
    } else {
      // Portrait
      cropHeight = bounds.height * 0.8;
      cropWidth = cropHeight * aspectRatio;
      if (cropWidth > bounds.width * 0.8) {
        cropWidth = bounds.width * 0.8;
        cropHeight = cropWidth / aspectRatio;
      }
    }

    return Rect.fromCenter(
      center: bounds.center,
      width: cropWidth,
      height: cropHeight,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (overlayType == CropOverlayType.none) return;

    final paint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = gridLineThickness;

    // Calculate crop area
    final cropRect = _calculateCropRect(size);

    // Create overlay path
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final cropPath = Path();
    if (overlayType == CropOverlayType.circle) {
      final radius = min(cropRect.width, cropRect.height) / 2;
      cropPath.addOval(
        Rect.fromCircle(center: cropRect.center, radius: radius),
      );
    } else {
      cropPath.addRect(cropRect);
    }

    // Draw overlay
    final finalPath = Path.combine(
      PathOperation.difference,
      overlayPath,
      cropPath,
    );
    canvas.drawPath(finalPath, paint);

    // Draw border
    if (overlayType == CropOverlayType.circle) {
      final radius = min(cropRect.width, cropRect.height) / 2;
      canvas.drawCircle(cropRect.center, radius, borderPaint);
    } else {
      canvas.drawRect(cropRect, borderPaint);

      // Draw grid lines
      if (showGrid) {
        _drawGrid(canvas, cropRect, gridPaint);
      }
    }
  }

  Rect _calculateCropRect(Size size) =>
      calculateCropRect(size, aspectRatio, contentRect: contentRect);

  void _drawGrid(Canvas canvas, Rect cropRect, Paint gridPaint) {
    // Vertical lines
    canvas.drawLine(
      Offset(cropRect.left + cropRect.width / 3, cropRect.top),
      Offset(cropRect.left + cropRect.width / 3, cropRect.bottom),
      gridPaint,
    );
    canvas.drawLine(
      Offset(cropRect.left + 2 * cropRect.width / 3, cropRect.top),
      Offset(cropRect.left + 2 * cropRect.width / 3, cropRect.bottom),
      gridPaint,
    );

    // Horizontal lines
    canvas.drawLine(
      Offset(cropRect.left, cropRect.top + cropRect.height / 3),
      Offset(cropRect.right, cropRect.top + cropRect.height / 3),
      gridPaint,
    );
    canvas.drawLine(
      Offset(cropRect.left, cropRect.top + 2 * cropRect.height / 3),
      Offset(cropRect.right, cropRect.top + 2 * cropRect.height / 3),
      gridPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
