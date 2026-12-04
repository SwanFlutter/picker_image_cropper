// ignore_for_file: prefer_initializing_formals

import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Result of image cropping operation that can contain both bytes and a file path.
///
/// On native platforms (Android, iOS, Windows, macOS, Linux) you can reconstruct
/// a `dart:io File` from [filePath]:
/// ```dart
/// import 'dart:io';
/// final file = File(result.filePath!);
/// ```
class CropResult extends Equatable {
  /// The cropped image as bytes (null if not requested)
  final Uint8List? bytes;

  /// The file path where the cropped image was saved (null if bytes-only output)
  final String? filePath;

  const CropResult({this.bytes, this.filePath});

  /// Creates a result with only bytes
  const CropResult.bytes(Uint8List bytes) : bytes = bytes, filePath = null;

  /// Creates a result with only a file path
  const CropResult.file(String filePath) : bytes = null, filePath = filePath;

  /// Creates a result with both bytes and a file path
  const CropResult.both({required this.bytes, required this.filePath});

  /// Whether this result contains bytes
  bool get hasBytes => bytes != null;

  /// Whether this result contains a file path
  bool get hasFile => filePath != null;

  /// Alias for [hasFile] — checks whether a file path is available
  bool get hasFilePath => filePath != null;

  /// Get the actual file path
  String? get actualFilePath => filePath;

  /// Get the size of bytes (0 if no bytes)
  int get bytesSize => bytes?.length ?? 0;

  /// Whether this result is empty (no bytes and no file path)
  bool get isEmpty => bytes == null && filePath == null;

  /// Whether this result has any content
  bool get isNotEmpty => !isEmpty;

  @override
  List<Object?> get props => [bytes, filePath];

  @override
  String toString() {
    final parts = <String>[];
    if (hasBytes) parts.add('bytes: $bytesSize bytes');
    if (hasFile) parts.add('filePath: $filePath');
    return 'CropResult(${parts.join(', ')})';
  }

  /// Convert to a Map for debugging/serialization
  Map<String, dynamic> toMap() {
    return {
      'hasBytes': hasBytes,
      'bytesSize': bytesSize,
      'hasFile': hasFile,
      'filePath': filePath,
    };
  }
}
