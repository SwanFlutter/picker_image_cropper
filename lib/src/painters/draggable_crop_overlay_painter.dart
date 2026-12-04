import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../enums/crop_overlay_type.dart';

/// Custom painter for draggable crop overlay with handles
class DraggableCropOverlayPainter extends CustomPainter {
  final Rect cropBox;
  final CropOverlayType overlayType;
  final Color overlayColor;
  final Color borderColor;
  final Color handleColor;
  final Color gridColor;
  final bool showGrid;
  final double gridLineThickness;
  final double borderWidth;
  final double handleSize;
  final bool isDragging;
  final bool isResizing;

  DraggableCropOverlayPainter({
    required this.cropBox,
    required this.overlayType,
    required this.overlayColor,
    this.borderColor = Colors.white,
    this.handleColor = Colors.blue,
    this.gridColor = Colors.white54,
    this.showGrid = true,
    this.gridLineThickness = 1.0,
    this.borderWidth = 2.0,
    this.handleSize = 20.0,
    this.isDragging = false,
    this.isResizing = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (overlayType == CropOverlayType.none) return;

    final overlayPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final handlePaint = Paint()
      ..color = handleColor
      ..style = PaintingStyle.fill;

    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = gridLineThickness;

    // Create overlay path (everything except crop area)
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final cropPath = Path();
    if (overlayType == CropOverlayType.circle) {
      final radius = min(cropBox.width, cropBox.height) / 2;
      cropPath.addOval(Rect.fromCircle(center: cropBox.center, radius: radius));
    } else {
      cropPath.addRect(cropBox);
    }

    // Draw overlay
    final finalPath = Path.combine(
      PathOperation.difference,
      overlayPath,
      cropPath,
    );
    canvas.drawPath(finalPath, overlayPaint);

    // Draw border and handles
    if (overlayType == CropOverlayType.circle) {
      final radius = min(cropBox.width, cropBox.height) / 2;
      canvas.drawCircle(cropBox.center, radius, borderPaint);
      _drawCircleHandles(canvas, cropBox.center, radius, handlePaint);
    } else {
      canvas.drawRect(cropBox, borderPaint);

      // Draw grid lines
      if (showGrid) {
        _drawGrid(canvas, cropBox, gridPaint);
      }

      // Draw resize handles
      _drawRectangleHandles(canvas, cropBox, handlePaint);
    }
  }

  void _drawGrid(Canvas canvas, Rect rect, Paint gridPaint) {
    // Vertical lines
    canvas.drawLine(
      Offset(rect.left + rect.width / 3, rect.top),
      Offset(rect.left + rect.width / 3, rect.bottom),
      gridPaint,
    );
    canvas.drawLine(
      Offset(rect.left + 2 * rect.width / 3, rect.top),
      Offset(rect.left + 2 * rect.width / 3, rect.bottom),
      gridPaint,
    );

    // Horizontal lines
    canvas.drawLine(
      Offset(rect.left, rect.top + rect.height / 3),
      Offset(rect.right, rect.top + rect.height / 3),
      gridPaint,
    );
    canvas.drawLine(
      Offset(rect.left, rect.top + 2 * rect.height / 3),
      Offset(rect.right, rect.top + 2 * rect.height / 3),
      gridPaint,
    );
  }

  void _drawRectangleHandles(Canvas canvas, Rect rect, Paint handlePaint) {
    final handles = [
      rect.topLeft, // 0: Top-left
      Offset(rect.center.dx, rect.top), // 1: Top
      rect.topRight, // 2: Top-right
      Offset(rect.right, rect.center.dy), // 3: Right
      rect.bottomRight, // 4: Bottom-right
      Offset(rect.center.dx, rect.bottom), // 5: Bottom
      rect.bottomLeft, // 6: Bottom-left
      Offset(rect.left, rect.center.dy), // 7: Left
    ];

    for (final handle in handles) {
      canvas.drawCircle(handle, handleSize / 2, handlePaint);

      // Draw white border around handle for better visibility
      canvas.drawCircle(
        handle,
        handleSize / 2,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  void _drawCircleHandles(
    Canvas canvas,
    Offset center,
    double radius,
    Paint handlePaint,
  ) {
    // Draw handles at cardinal directions for circle
    final handles = [
      Offset(center.dx, center.dy - radius), // Top
      Offset(center.dx + radius, center.dy), // Right
      Offset(center.dx, center.dy + radius), // Bottom
      Offset(center.dx - radius, center.dy), // Left
    ];

    for (final handle in handles) {
      canvas.drawCircle(handle, handleSize / 2, handlePaint);

      // Draw white border around handle for better visibility
      canvas.drawCircle(
        handle,
        handleSize / 2,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
