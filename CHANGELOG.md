## 1.2.0

### 🧩 WASM compatibility

* **WASM-ready**: bumped `image_picker_master` to `^1.1.0`. That release guards its web implementation with `if (dart.library.js_interop)` instead of `if (dart.library.html)`, so the package is no longer reported as importing `dart:html` and compiles under `dart2wasm`.
* **Runtime fix on wasm**: with the old guard `dart.library.html` is `false` on `dart2wasm`, so the *stub* implementation was selected and `pickImage` / `capturePhoto` threw `UnsupportedError` on wasm builds. The real web implementation is now used on both `dart2js` and `dart2wasm`.
* No public API changes — existing code keeps working.

---


## 1.1.0

### 🔧 Fixes — no more stretched / distorted crops (Windows, desktop, mobile)

* **Stretched preview image fixed**: `Image.memory(cacheWidth:, cacheHeight:)` decodes with `ResizeImagePolicy.exact`, which forces the bitmap into fixed width/height and squashes images whose aspect ratio differs from the viewport. The preview now uses `ResizeImage(..., policy: ResizeImagePolicy.fit)` and an explicit `BoxFit.contain` box computed from the image's real pixel size — a 4:1 photo in a portrait window is letterboxed instead of stretched, and vice versa.
* **Crop area now measured, not guessed**: the crop frame used to be sized from `MediaQuery.size.height * 0.6`, which drifts from the real layout (app bar, toolbar, safe areas). It is now measured with `LayoutBuilder`, so the crop box and overlay always sit on the actual image.
* **Crop honours pan & zoom**: exported crops now map the crop box through the `InteractiveViewer` transform, so pinching/zooming before cropping crops what the user actually sees.
* **Rotation-aware crop**: the image's displayed size is swapped for odd quarter turns before fitting, so rotated photos keep their true proportions.
* **Native crop path corrected**: `cropImageNative` is now given a container that matches the rotated image's own aspect ratio, making the plug-in's `BoxFit.contain` mapping exact instead of offset-prone.
* **Dart fallback**: the isolate crop path now receives a normalised rect of the rotated source image instead of screen coordinates.

### ✅ Tests

* Added `CropGeometry` unit tests covering aspect-ratio preservation, rotation swapping, pan/zoom mapping and out-of-bounds clamping.
* Added `cropper_layout_test.dart`, rendering real images and asserting the preview keeps its aspect ratio in both portrait and landscape windows.

---

## 1.0.0

### 🎉 Stable Release & SDK Updates

* **Stable v1.0.0 Release**: Official stable release of `picker_image_cropper`.
* **SDK Upgrades**: Updated Dart SDK constraint to `^3.14.0` and Flutter requirement.
* **Dependency Upgrades**:
  - Upgraded `equatable` to `^3.0.0`.
  - Upgraded `image` to `^4.12.0`.
  - Added support for latest package versions.
* **Testing & Documentation**: Added comprehensive unit tests and updated documentation badges.

---

## 0.0.7

### 🚀 Major Updates

* **Updated package version** to 0.0.7 with latest dependency versions
* **Fixed pub.dev compatibility issues**: Updated repository URLs to valid addresses
* **Dependency updates**: 
  - Upgraded `equatable` from ^2.1.0 to ^3.0.0 to support latest stable version
  - Updated `image` from ^4.9.2 to ^4.12.0 for latest features and bug fixes
* **Improved documentation** with enhanced README and installation instructions
* **Added WebP support** for optimized image output
* **Enhanced native image processing** for better performance on all platforms

---

## 0.0.6

* Fix bug gradle

---


## 0.0.5

### 🔧 Fixes

* Edit LICENSE


---

## 0.0.4

### ⚡ Performance — Native crop pipeline (~10× faster)

* **Native image load**: Added `resizeImageForCropper()` call on first open — uses `BitmapFactory.inSampleSize` (Android), `CGImageSourceCreateThumbnailAtIndex` (iOS/macOS), GDI+ (Windows), gdk-pixbuf (Linux), and Canvas 2D (Web). Preview load drops from ~11 s to ~800 ms on a 2 MB JPEG.
* **Native crop**: `_performCropWithResult` now calls `cropImageNative()` first (non-web). Full decode → rotate → crop → encode runs natively on a background thread in ~100–200 ms, replacing a Dart `compute()` isolate that took ~3 700 ms.
* **WebP output**: Added `OutputFormat` enum (`jpeg`, `png`, `webpLossy`, `webpLossless`). Pass `outputFormat: OutputFormat.webpLossy` for ~30 % smaller files. Circle crops auto-upgrade to `png`/`webpLossless` for transparency. Dart isolate fallback (web) still uses JPEG/PNG.
* **Dart isolate fallback**: Still available for web or when native fails. `_compressImageBytesIsolate` runs via `compute()` (background isolate) instead of blocking the UI thread.

### 🔧 Fixes

* **Web/WASM**: Removed `dart:io` direct import from `modern_image_cropper.dart` — file I/O is now fully routed through conditional platform stubs (`file_reader_native.dart` / `file_reader_stub.dart`). Package is web-compatible again.
* **Extension bug**: `_saveToTempFilePath` was always writing `.png` for rectangle crops — now correctly uses the chosen `OutputFormat` extension.
* **`return Future` lint**: Fixed `return _pushCropper(...)` inside `try` block (missing `await`) in `capturePhoto`.
* Removed unused methods: `_performCrop`, `_calculateDraggableCropRect`, `_calculateStaticCropRect`, `_applyCircleMask`.

### 🆕 API additions

* `OutputFormat` enum exported from the package barrel — `jpeg` | `png` | `webpLossy` | `webpLossless`.
* `outputFormat` parameter added to `ModernImageCropper`, `pickAndCrop`, `capturePhoto`, `captureAndCrop`, `pickFromGalleryAndCrop`, `cropImage`, `cropImageWithCallback`, `cropImageWithResult`, `pickAndCropWithResult`, `pickAndCropWithCallback`. Default is `OutputFormat.jpeg` — fully backwards-compatible.

---

## 0.0.3

### 🐛 Bug Fixes & Compatibility
* **Web/WASM compatibility**: Removed unconditional `dart:io` imports that broke web and WASM compilation
* `CropResult` no longer holds a `dart:io File` field — replaced with `String? filePath` for full cross-platform support. On native platforms reconstruct with `File(result.filePath!)`
* `ModernImageCropper` and `ImagePickerCropper` no longer import `dart:io` directly — file I/O is handled via conditional imports (`dart.library.io`) with web stubs
* **API change**: `cropImage`, `cropImageWithCallback`, `cropImageWithResult` now take `String imagePath` instead of `File imageFile`
* **API change**: `OnImagePickerCompleted` callback signature changed from `Function(File? file, Uint8List? bytes)` to `Function(String? filePath, Uint8List? bytes)`
* **API change**: `OnFilePickerCompleted` callback signature changed from `Function(File file)` to `Function(String filePath)`
* Fixed `ListTile` assertion: wrapped `SwitchListTile` in `Material(color: Colors.transparent)` inside example app to prevent invisible ink splash

---

## 0.0.2

* Fix support for web

---

## 0.0.1

### ✨ New Features
* **Camera Capture**: Added `capturePhoto()` method for direct camera capture with automatic cropping
* **Dual Output Support**: Get both bytes (Uint8List) and file outputs with path information
* **Modern UI**: Professional-looking interface with customizable themes
* **Multiple Aspect Ratios**: Support for free, square, 4:3, 16:9, 3:2, and 3:4 ratios
* **Shape Options**: Rectangle and circle cropping overlays
* **Interactive Cropping**: Draggable crop box with resize handles
* **Image Transformations**: Rotate, zoom, and reset functionality
* **Grid Overlay**: Toggle grid lines for better alignment
* **Theme Customization**: Dark, light, and blue themes
* **Cross-platform**: Works on Android, iOS, and other Flutter platforms

### 📱 Camera Integration
* `ImagePickerCropper.capturePhoto()` - Capture from camera and crop in one step
* `ImagePickerCropper.pickFromGalleryAndCrop()` - Pick from gallery and crop
* `ImagePickerCropper.captureAndCrop()` - Alternative camera capture method
* Comprehensive error handling for camera permissions and availability
* Support for compression settings and quality control

### 🎨 UI/UX Improvements
* Modern, professional interface design
* Smooth animations and transitions
* Responsive layout for different screen sizes
* Intuitive gesture controls

### 🔧 Technical Features
* Efficient image processing with the `image` package
* Memory-optimized handling of large images
* Support for both web and mobile platforms

### 📚 Documentation
* Comprehensive README with usage examples
* Complete example app demonstrating all features
* Error handling guidelines
* API reference documentation
