import 'dart:typed_data';

/// Stub for web/WASM — reading a file by path is not supported.
Future<Uint8List?> readFileByPath(String filePath) async => null;

/// Stub — always returns false on web.
bool fileExistsAtPath(String filePath) => false;

/// Stub — always returns null on web.
Future<Uint8List?> readBytesFromPath(String filePath) async => null;
