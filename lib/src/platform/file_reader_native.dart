import 'dart:io';
import 'dart:typed_data';

/// Native implementation — reads bytes from a file at [filePath].
Future<Uint8List?> readFileByPath(String filePath) async {
  final file = File(filePath);
  if (!await file.exists()) return null;
  return await file.readAsBytes();
}

/// Returns true if a file exists at [filePath] (native only).
bool fileExistsAtPath(String filePath) => File(filePath).existsSync();

/// Reads bytes from [filePath] directly via dart:io (native only).
/// Returns null if the file does not exist.
Future<Uint8List?> readBytesFromPath(String filePath) async {
  final file = File(filePath);
  if (!file.existsSync()) return null;
  return file.readAsBytes();
}
