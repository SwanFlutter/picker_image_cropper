/// Enum defining different output types for cropped images
enum OutputType {
  /// Return only bytes (Uint8List) - default behavior
  bytes,

  /// Return only file with path information
  file,

  /// Return both bytes and file with path information
  both;

  /// Human-readable description for UI
  String get description {
    switch (this) {
      case OutputType.bytes:
        return 'Bytes Only';
      case OutputType.file:
        return 'File Only';
      case OutputType.both:
        return 'Both (Bytes + File)';
    }
  }
}
