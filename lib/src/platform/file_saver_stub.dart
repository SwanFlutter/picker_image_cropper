/// Stub implementation for web/WASM — file saving is not supported.
Future<String?> saveToTempFile(List<int> bytes, String fileName) async {
  // Web cannot write to the local file system.
  // Return null; callers should check and handle accordingly.
  return null;
}
