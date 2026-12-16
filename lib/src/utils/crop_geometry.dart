import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Pure geometry helpers shared by the cropper UI and the crop pipeline.
///
/// All values are in logical pixels unless stated otherwise.
class CropGeometry {
  const CropGeometry._();

  /// Returns [size] with width and height swapped when [quarterTurns] is odd.
  ///
  /// This is the size of the image after `RotatedBox(quarterTurns: ...)`.
  static Size swapped(Size size, int quarterTurns) {
    return quarterTurns.isOdd ? Size(size.height, size.width) : size;
  }

  /// Fits [content] inside [box] preserving its aspect ratio (`BoxFit.contain`).
  ///
  /// The returned rectangle is centred inside [box] — exactly the area an
  /// `Image` with `BoxFit.contain` paints into.
  static Rect containRect(Size content, Size box) {
    if (content.width <= 0 ||
        content.height <= 0 ||
        box.width <= 0 ||
        box.height <= 0) {
      return Offset.zero & box;
    }
    final double scale = math.min(
      box.width / content.width,
      box.height / content.height,
    );
    final double width = content.width * scale;
    final double height = content.height * scale;
    return Rect.fromLTWH(
      (box.width - width) / 2,
      (box.height - height) / 2,
      width,
      height,
    );
  }

  /// Applies a 2D transform (no perspective) to [point].
  static Offset transformPoint(Matrix4 matrix, Offset point) {
    final List<double> s = matrix.storage;
    final double x = s[0] * point.dx + s[4] * point.dy + s[12];
    final double y = s[1] * point.dx + s[5] * point.dy + s[13];
    return Offset(x, y);
  }

  /// Returns the inverse of [matrix], or null when it is not invertible.
  static Matrix4? invert(Matrix4 matrix) {
    final Matrix4 inverse = Matrix4.copy(matrix);
    final double determinant = inverse.invert();
    if (determinant == 0 || determinant.isNaN || determinant.isInfinite) {
      return null;
    }
    return inverse;
  }

  /// Maps a crop box expressed in **viewport** coordinates to a normalised
  /// rectangle inside the **rotated** image frame.
  ///
  /// `(0, 0)` is the top-left of the rotated image and `(1, 1)` its
  /// bottom-right. [displayRect] is where the rotated image is painted inside
  /// the interactive viewer's child box and [transform] is the viewer's current
  /// matrix (viewport = transform × child). Because rotation is always a
  /// multiple of 90°, the axis-aligned crop box stays axis-aligned.
  ///
  /// Returns null when the geometry is not usable yet.
  static Rect? cropBoxToNormalizedSource({
    required Rect cropBox,
    required Rect displayRect,
    required Matrix4 transform,
  }) {
    if (displayRect.width <= 0 || displayRect.height <= 0) return null;
    final Matrix4? inverse = invert(transform);
    if (inverse == null) return null;

    double minU = double.infinity;
    double minV = double.infinity;
    double maxU = double.negativeInfinity;
    double maxV = double.negativeInfinity;

    for (final Offset viewportPoint in <Offset>[
      cropBox.topLeft,
      cropBox.topRight,
      cropBox.bottomRight,
      cropBox.bottomLeft,
    ]) {
      final Offset childPoint = transformPoint(inverse, viewportPoint);
      final double u = (childPoint.dx - displayRect.left) / displayRect.width;
      final double v = (childPoint.dy - displayRect.top) / displayRect.height;
      minU = math.min(minU, u);
      minV = math.min(minV, v);
      maxU = math.max(maxU, u);
      maxV = math.max(maxV, v);
    }

    minU = minU.clamp(0.0, 1.0);
    minV = minV.clamp(0.0, 1.0);
    maxU = maxU.clamp(0.0, 1.0);
    maxV = maxV.clamp(0.0, 1.0);

    if (maxU - minU <= 0 || maxV - minV <= 0) return null;
    return Rect.fromLTRB(minU, minV, maxU, maxV);
  }

  /// Converts a normalised rectangle of the rotated image into the coordinate
  /// system of a container where that image is painted with `BoxFit.contain`.
  ///
  /// The native crop plug-ins always map container coordinates this way, so
  /// passing the result keeps pan, zoom and rotation in sync with the preview.
  static Rect normalizedToContainerRect({
    required Rect normalized,
    required Size rotatedImageSize,
    required Size container,
  }) {
    final Rect display = containRect(rotatedImageSize, container);
    return Rect.fromLTRB(
      display.left + normalized.left * display.width,
      display.top + normalized.top * display.height,
      display.left + normalized.right * display.width,
      display.top + normalized.bottom * display.height,
    );
  }
}
