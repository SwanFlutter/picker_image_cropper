/// Represents an aspect ratio for cropping
class CropAspectRatio {
  final int ratioX;
  final int ratioY;

  const CropAspectRatio({required this.ratioX, required this.ratioY});

  /// Free aspect ratio (no constraints)
  factory CropAspectRatio.free() {
    return const CropAspectRatio(ratioX: 0, ratioY: 0);
  }

  /// Square aspect ratio (1:1)
  factory CropAspectRatio.square() {
    return const CropAspectRatio(ratioX: 1, ratioY: 1);
  }

  /// Standard photo aspect ratio (4:3)
  factory CropAspectRatio.standard() {
    return const CropAspectRatio(ratioX: 4, ratioY: 3);
  }

  /// Widescreen aspect ratio (16:9)
  factory CropAspectRatio.widescreen() {
    return const CropAspectRatio(ratioX: 16, ratioY: 9);
  }

  /// Photo aspect ratio (3:2)
  factory CropAspectRatio.photo() {
    return const CropAspectRatio(ratioX: 3, ratioY: 2);
  }

  /// Portrait aspect ratio (3:4)
  factory CropAspectRatio.portrait() {
    return const CropAspectRatio(ratioX: 3, ratioY: 4);
  }

  /// Get aspect ratio as double
  double get aspectRatio {
    if (ratioX == 0 || ratioY == 0) return 0.0;
    return ratioX / ratioY;
  }

  /// Check if this is a free aspect ratio
  bool get isFree => ratioX == 0 && ratioY == 0;

  /// Get display name for the aspect ratio
  String get displayName {
    if (isFree) return 'Free';
    return '$ratioX:$ratioY';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CropAspectRatio &&
        other.ratioX == ratioX &&
        other.ratioY == ratioY;
  }

  @override
  int get hashCode => ratioX.hashCode ^ ratioY.hashCode;
}
