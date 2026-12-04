/// Output image format for the cropped result.
///
/// WebP produces the smallest files (~25–35 % smaller than JPEG at the same
/// quality).  `webp_lossy` is the best default for photos; `webp_lossless` for
/// graphics/screenshots.  On platforms where native WebP encode is unavailable
/// (iOS < 14, macOS < 11, Windows, Linux) the plugin automatically falls back
/// to JPEG so the call never fails.
enum OutputFormat {
  /// JPEG — widely compatible, good for photos.
  jpeg,

  /// PNG — lossless, supports transparency (circle crops).
  png,

  /// WebP lossy — smallest size, best for photos.
  /// Falls back to JPEG on unsupported platforms.
  webpLossy,

  /// WebP lossless — lossless + transparency support.
  /// Falls back to PNG on unsupported platforms.
  webpLossless;

  /// Converts to the string expected by `cropImageNative()`.
  String get nativeKey => switch (this) {
    OutputFormat.jpeg => 'jpeg',
    OutputFormat.png => 'png',
    OutputFormat.webpLossy => 'webp_lossy',
    OutputFormat.webpLossless => 'webp_lossless',
  };

  /// File extension for this format.
  String get extension => switch (this) {
    OutputFormat.jpeg => 'jpg',
    OutputFormat.png => 'png',
    OutputFormat.webpLossy => 'webp',
    OutputFormat.webpLossless => 'webp',
  };
}
