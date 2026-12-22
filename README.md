# picker_image_cropper

[![pub package including pre-releases](https://img.shields.io/pub/v/picker_image_cropper?include_prereleases&color=%23A0147B)](https://pub.dev/packages/picker_image_cropper)
[![Pub Points](https://img.shields.io/pub/points/picker_image_cropper)](https://pub.dev/packages/picker_image_cropper/score)
[![Pub Likes](https://img.shields.io/pub/likes/picker_image_cropper)](https://pub.dev/packages/picker_image_cropper/score)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://github.com/FlutterImageTools/picker_image_cropper/blob/main/LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B.svg?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2.svg?logo=dart)](https://dart.dev)
[![GitHub issues](https://img.shields.io/github/issues/FlutterImageTools/picker_image_cropper)](https://github.com/FlutterImageTools/picker_image_cropper/issues)
[![GitHub forks](https://img.shields.io/github/forks/FlutterImageTools/picker_image_cropper)](https://github.com/FlutterImageTools/picker_image_cropper/network/members)
[![GitHub stars](https://img.shields.io/github/stars/FlutterImageTools/picker_image_cropper)](https://github.com/FlutterImageTools/picker_image_cropper/stargazers)

[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows%20%7C%20Linux-blue.svg)](https://pub.dev/packages/picker_image_cropper)

A comprehensive Flutter package for selecting and cropping images with a modern UI and advanced features. Supports Android, iOS, Web, Windows, macOS, and Linux.

## Features

- Pick images from the gallery or capture directly from the camera
- Draggable, resizable crop box with corner and edge handles
- Rectangle and circle crop overlays
- Multiple aspect ratios: Free, 1:1, 4:3, 16:9, 3:4
- Rotate image in 90° steps
- Zoom and pan with `InteractiveViewer`
- Toggle grid overlay for alignment
- Output as `Uint8List` bytes, file path, or both
- Dark, light, and blue built-in themes
- Fully cross-platform — no `dart:io` in the public API
- Internationalization support via `CropperLabels`
- WebP output format support for smaller file sizes
- Native image processing for better performance

## Installation

Add this to your `pubspec.yaml`:

```yaml
dependencies:
  picker_image_cropper: ^1.2.0
```

Then run:
```bash
flutter pub get
```

## Permissions

### Android
Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
```

### iOS
Add to `ios/Runner/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>Required to capture photos</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Required to pick images</string>
```

## Usage

### Pick from gallery and crop

```dart
final result = await ImagePickerCropper.pickAndCrop(
  context: context,
  outputType: OutputType.bytes,
);

if (result != null && result.hasBytes) {
  // use result.bytes
}
```

### Capture from camera and crop

```dart
final result = await ImagePickerCropper.capturePhoto(
  context: context,
  outputType: OutputType.both,
);

if (result != null) {
  final bytes = result.bytes;        // Uint8List?
  final path  = result.filePath;     // String? — use File(path!) on native
}
```

### Crop an existing image by path

```dart
final result = await ImagePickerCropper.cropImage(
  context: context,
  imagePath: '/path/to/image.jpg',
  outputType: OutputType.bytes,
);
```

### Callback-based API

```dart
await ImagePickerCropper.pickAndCropWithCallback(
  context: context,
  onCompleted: (String? filePath, Uint8List? bytes) {
    // handle result
  },
  onBytesCompleted: (Uint8List bytes) {
    // bytes only
  },
  onFileCompleted: (String filePath) {
    // file path only — reconstruct File(filePath) on native if needed
  },
);
```

### Use `ModernImageCropper` widget directly

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => ModernImageCropper(
      imageFile: xFile,                        // XFile, _XFileWrapper, or String path
      aspectRatio: 1.0,                        // 0.0 = free
      overlayType: CropOverlayType.circle,
      outputType: OutputType.bytes,
      theme: CropperTheme.dark,
      onCropCompletedWithResult: (CropResult result) {
        // result.bytes, result.filePath
      },
      onCancelled: () => Navigator.pop(context),
    ),
  ),
);
```

## CropResult

| Property | Type | Description |
|---|---|---|
| `bytes` | `Uint8List?` | Cropped image as bytes |
| `filePath` | `String?` | Path to the saved temp file |
| `hasBytes` | `bool` | Whether bytes are present |
| `hasFile` | `bool` | Whether a file path is present |
| `isEmpty` | `bool` | True when both are null |
| `bytesSize` | `int` | Size of bytes in bytes |

> On native platforms you can reconstruct a `dart:io File` with:
> ```dart
> import 'dart:io';
> final file = File(result.filePath!);
> ```

## OutputType

| Value | Description |
|---|---|
| `OutputType.bytes` | Return bytes only (default) |
| `OutputType.file` | Save to temp file and return path |
| `OutputType.both` | Return both bytes and file path |

## Themes

```dart
CropperTheme.dark   // default
CropperTheme.light
CropperTheme.blue
```

Or build your own:

```dart
CropperTheme(
  backgroundColor: Colors.black,
  appBarColor: Colors.grey[900]!,
  cropBorderColor: Colors.white,
  // ...
)
```

## Internationalization

```dart
ModernImageCropper(
  labels: CropperLabels(
    cropImageTitle: 'Crop Image',
    cropButtonText: 'Done',
    rotateButtonText: 'Rotate',
    resetButtonText: 'Reset',
    gridButtonText: 'Grid',
    ratioText: 'Ratio',
    shapeText: 'Shape',
    loadingImageText: 'Loading...',
    errorLoadingImageText: 'Error loading image',
    failedToLoadImageText: 'Failed to load image',
  ),
  // ...
)
```

A Persian preset is included: `CropperLabels.persian`.

## Platform notes

- **Web**: File output (`OutputType.file`) returns `null` for `filePath` since the browser has no writable file system. Use `OutputType.bytes` on web.
- **WASM**: WASM-ready (requires `image_picker_master: ^1.1.0`). File output is unavailable on web/wasm — use `OutputType.bytes`.
- **Windows / Linux / macOS**: Full support including file output to the system temp directory.
