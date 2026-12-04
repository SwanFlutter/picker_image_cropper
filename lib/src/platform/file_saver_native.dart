import 'dart:io';

import 'package:path/path.dart' as path;

/// Native implementation — writes [bytes] to a temp file and returns its path.
Future<String?> saveToTempFile(List<int> bytes, String fileName) async {
  final Directory tempDir = Directory.systemTemp;
  final filePath = path.join(tempDir.path, fileName);
  final file = File(filePath);
  await file.writeAsBytes(bytes);
  return filePath;
}
