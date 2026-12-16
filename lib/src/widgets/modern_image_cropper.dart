import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker_master/image_picker_master.dart';

import '../enums/crop_overlay_type.dart';
import '../enums/output_format.dart';
import '../enums/output_type.dart';
import '../models/crop_result.dart';
import '../models/cropper_labels.dart';
import '../painters/crop_overlay_painter.dart';
import '../painters/draggable_crop_overlay_painter.dart';
import '../platform/file_reader.dart';
import '../platform/file_saver.dart';
import '../themes/cropper_theme.dart';
import '../utils/crop_geometry.dart';

/// Modern image cropper widget with professional UI.
class ModernImageCropper extends StatefulWidget {
  /// Image file to crop. Accepts a [PickedFile], [XFile], [String] path,
  /// or any object with a `.path` / `.bytes` / `.readAsBytes()` member.
  final dynamic imageFile;

  /// Theme for the cropper.
  final CropperTheme? theme;

  /// Aspect ratio for cropping (0 = free aspect ratio).
  final double aspectRatio;

  /// Type of crop overlay.
  final CropOverlayType overlayType;

  /// Whether to show grid lines inside the crop box.
  final bool showGrid;

  /// Maximum scale factor for the [InteractiveViewer].
  final double maxScale;

  /// Whether to use the draggable crop box (true) or the fixed overlay (false).
  final bool useDraggableCropper;

  /// Type of output to generate — bytes, file path, or both.
  final OutputType outputType;

  /// Output image format.
  ///
  /// Defaults to [OutputFormat.jpeg].
  /// Use [OutputFormat.webpLossy] for ~30 % smaller files.
  /// Circle crops automatically upgrade to [OutputFormat.png] or
  /// [OutputFormat.webpLossless] to preserve alpha transparency.
  final OutputFormat outputFormat;

  /// Legacy callback — receives only [Uint8List] bytes.
  final Function(Uint8List)? onCropCompleted;

  /// Preferred callback — receives a full [CropResult].
  final Function(CropResult)? onCropCompletedWithResult;

  /// Called when the user cancels without cropping.
  final VoidCallback? onCancelled;

  /// Labels for localisation / copy customisation.
  final CropperLabels labels;

  const ModernImageCropper({
    super.key,
    required this.imageFile,
    this.theme,
    this.aspectRatio = 1.0,
    this.overlayType = CropOverlayType.rectangle,
    this.showGrid = true,
    this.maxScale = 3.0,
    this.useDraggableCropper = true,
    this.outputType = OutputType.bytes,
    this.outputFormat = OutputFormat.jpeg,
    this.onCropCompleted,
    this.onCropCompletedWithResult,
    this.onCancelled,
    this.labels = const CropperLabels(),
  });

  @override
  State<ModernImageCropper> createState() => _ModernImageCropperState();
}

class _ModernImageCropperState extends State<ModernImageCropper> {
  late TransformationController _transformationController;
  late GlobalKey _cropperKey;
  late double _currentAspectRatio;
  late CropOverlayType _currentOverlayType;
  late bool _showGrid;
  int _rotationTurns = 0;
  Uint8List? _imageBytes;
  bool _isCropping = false;

  /// Intrinsic (pixel) size of [_imageBytes].
  Size? _imagePixelSize;

  /// Size of the black frame the image is painted into.
  Size _cropAreaSize = Size.zero;

  Rect _cropBox = Rect.zero;
  bool _isDragging = false;
  bool _isResizing = false;
  int _resizeHandle = -1;
  Offset _lastPanPoint = Offset.zero;

  CropperTheme get _effectiveTheme => widget.theme ?? CropperTheme.dark;

  // ── Effective output format ───────────────────────────────────────────────
  /// Circle crops must be PNG or WebP-lossless to preserve alpha transparency.
  OutputFormat get _effectiveFormat {
    if (_currentOverlayType != CropOverlayType.circle) {
      return widget.outputFormat;
    }
    return switch (widget.outputFormat) {
      OutputFormat.jpeg => OutputFormat.png,
      OutputFormat.webpLossy => OutputFormat.webpLossless,
      _ => widget.outputFormat,
    };
  }

  /// File path of the source image (used by the native crop pipeline).
  String? get _originalFilePath {
    try {
      final dynamic rawPath = widget.imageFile.path;
      if (rawPath is String && rawPath.isNotEmpty) return rawPath;
    } catch (_) {}
    if (widget.imageFile is String) return widget.imageFile as String;
    return null;
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController();
    _cropperKey = GlobalKey();
    _currentAspectRatio = widget.aspectRatio;
    _currentOverlayType = widget.overlayType;
    _showGrid = widget.showGrid;
    _loadImageBytes();
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  // ── Image loading ─────────────────────────────────────────────────────────

  Future<void> _loadImageBytes() async {
    try {
      // Native resize (~50–200 ms) on all non-web platforms.
      if (!kIsWeb) {
        final filePath = _originalFilePath;
        if (filePath != null) {
          final resizedPath = await ImagePickerMaster.instance
              .resizeImageForCropper(path: filePath, maxSize: 1200);
          if (resizedPath != null && resizedPath.isNotEmpty) {
            if (fileExistsAtPath(resizedPath)) {
              final bytes = await readBytesFromPath(resizedPath);
              if (bytes != null && bytes.isNotEmpty && mounted) {
                setState(() => _imageBytes = bytes);
                _precacheImage(bytes);
                return;
              }
            }
          }
        }
      }

      // Dart fallback (web, or native resize unavailable).
      Uint8List bytes = await _readBytesFromFile(widget.imageFile);
      if (bytes.length > 2 * 1024 * 1024) {
        bytes = await compute(_compressImageBytesIsolate, bytes);
      }
      if (mounted) {
        setState(() => _imageBytes = bytes.isNotEmpty ? bytes : Uint8List(0));
        if (bytes.isNotEmpty) _precacheImage(bytes);
      }
    } catch (_) {
      if (mounted) setState(() => _imageBytes = Uint8List(0));
    }
  }

  void _precacheImage(Uint8List bytes) {
    try {
      final provider = _imageProviderFor(bytes);
      final ImageStream stream = provider.resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (ImageInfo info, bool _) {
          if (!mounted) {
            stream.removeListener(listener);
            return;
          }
          final Size decoded = Size(
            info.image.width.toDouble(),
            info.image.height.toDouble(),
          );
          if (decoded.width > 0 && decoded.height > 0) {
            setState(() {
              _imagePixelSize = decoded;
              _cropBox = _initialCropBox();
            });
          }
          stream.removeListener(listener);
        },
        onError: (Object error, StackTrace? stackTrace) {
          stream.removeListener(listener);
        },
      );
      stream.addListener(listener);
    } catch (_) {}
  }

  /// The exact provider used by [build] so the decoded image is cached once.
  ///
  /// `ResizeImagePolicy.fit` is essential here: with `Image.memory`'s
  /// `cacheWidth`/`cacheHeight` the engine decodes to *exactly* those
  /// dimensions, which distorts images whose aspect ratio differs from the
  /// viewport (the "stretched image" bug on Windows/desktop windows).
  ImageProvider _imageProviderFor(Uint8List bytes) {
    final dims = _cacheDimensions();
    return ResizeImage(
      MemoryImage(bytes),
      width: dims.width,
      height: dims.height,
      policy: ResizeImagePolicy.fit,
    );
  }

  ({int width, int height}) _cacheDimensions() {
    final Size screen = MediaQuery.sizeOf(context);
    final double dpr = MediaQuery.devicePixelRatioOf(context);
    // Decode budget based on the screen, never the image's own ratio, so the
    // provider key stays stable while the layout changes.
    final int width = (screen.width * dpr * 0.8).clamp(64, 1600).round();
    final int height = (screen.height * dpr * 0.8).clamp(64, 1600).round();
    return (width: width, height: height);
  }

  /// Reads raw bytes from the image file passed to the widget.
  Future<Uint8List> _readBytesFromFile(dynamic file) async {
    if (!kIsWeb) {
      // Path-based read (fastest on native).
      try {
        final dynamic rawPath = file.path;
        if (rawPath is String && rawPath.isNotEmpty) {
          if (fileExistsAtPath(rawPath)) {
            final bytes = await readBytesFromPath(rawPath);
            if (bytes != null) return bytes;
          }
        }
      } catch (_) {}

      // In-memory bytes already attached.
      try {
        final dynamic rawBytes = file.bytes;
        if (rawBytes != null) return _convertToUint8List(rawBytes);
      } catch (_) {}

      // XFile / PickedFile readAsBytes().
      try {
        final result = await (file.readAsBytes() as Future);
        return _convertToUint8List(result);
      } catch (_) {}
    } else {
      try {
        final dynamic rawBytes = file.bytes;
        if (rawBytes != null) return _convertToUint8List(rawBytes);
      } catch (_) {}

      try {
        final result = await (file.readAsBytes() as Future);
        return _convertToUint8List(result);
      } catch (_) {}
    }

    throw UnsupportedError(
      kIsWeb
          ? 'Unable to read image bytes on web platform.'
          : 'Unable to read bytes from file of type ${file.runtimeType}.',
    );
  }

  /// Converts any list-like type returned by platform channels to [Uint8List].
  Uint8List _convertToUint8List(dynamic bytes) {
    if (bytes is Uint8List) return bytes;
    if (bytes is List<int>) return Uint8List.fromList(bytes);
    if (bytes is List) return Uint8List.fromList(bytes.cast<int>());
    throw ArgumentError('Cannot convert ${bytes.runtimeType} to Uint8List.');
  }

  // ── Crop box initialisation ───────────────────────────────────────────────

  /// Size of the black frame the image is painted into (logical pixels).
  Size get _effectiveAreaSize => _cropAreaSize.isEmpty
      ? Size(
          math.max(1, MediaQuery.sizeOf(context).width - 32),
          math.max(1, MediaQuery.sizeOf(context).height * 0.6),
        )
      : _cropAreaSize;

  /// Size of the currently displayed image after rotation, or null while the
  /// intrinsic pixel size is still unknown.
  Size? get _rotatedImageSize {
    final Size? pixels = _imagePixelSize;
    if (pixels == null || pixels.isEmpty) return null;
    return CropGeometry.swapped(pixels, _rotationTurns);
  }

  /// The displayed (letterboxed) image rectangle inside the crop area.
  Rect get _displayedImageRect {
    final Size area = _effectiveAreaSize;
    final Size? image = _rotatedImageSize;
    if (image == null) return Offset.zero & area;
    return CropGeometry.containRect(image, area);
  }

  /// Centred crop box for the current aspect ratio, clamped to the image area.
  Rect _initialCropBox() {
    final Rect bounds = _displayedImageRect;
    if (bounds.width <= 0 || bounds.height <= 0) return _cropBox;

    final double ratio = _currentAspectRatio;
    final double maxWidth = bounds.width * 0.9;
    final double maxHeight = bounds.height * 0.9;

    double cropWidth, cropHeight;
    if (ratio <= 0) {
      cropWidth = maxWidth;
      cropHeight = maxHeight;
    } else if (maxWidth / ratio <= maxHeight) {
      cropWidth = maxWidth;
      cropHeight = maxWidth / ratio;
    } else {
      cropHeight = maxHeight;
      cropWidth = maxHeight * ratio;
    }

    return Rect.fromCenter(
      center: bounds.center,
      width: cropWidth,
      height: cropHeight,
    );
  }

  void _initializeCropBox() {
    if (!mounted) {
      _cropBox = _initialCropBox();
      return;
    }
    final Rect box = _initialCropBox();
    setState(() => _cropBox = box);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    Widget scaffold = Scaffold(
      backgroundColor: _effectiveTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: _effectiveTheme.appBarColor,
        foregroundColor: _effectiveTheme.appBarForegroundColor,
        title: Text(widget.labels.cropImageTitle),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            widget.onCancelled?.call();
            Navigator.of(context).pop();
          },
        ),
        actions: [
          TextButton(
            onPressed: _isCropping ? null : _cropImage,
            child: _isCropping
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _effectiveTheme.controlButtonActiveColor,
                      ),
                    ),
                  )
                : Text(
                    widget.labels.cropButtonText,
                    style: TextStyle(
                      color: _effectiveTheme.controlButtonActiveColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildToolbar(),
              _buildCropperArea(),
              _buildBottomControls(),
            ],
          ),
          if (_isCropping)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.4),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );

    if (Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) ==
        null) {
      scaffold = Localizations(
        locale: const Locale('en', 'US'),
        delegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        child: scaffold,
      );
    }

    return scaffold;
  }

  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _effectiveTheme.toolbarColor,
        border: Border(
          bottom: BorderSide(color: _effectiveTheme.toolbarBorderColor),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  widget.labels.ratioText,
                  style: TextStyle(
                    color: _effectiveTheme.dropdownIconColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: _effectiveTheme.controlButtonColor,
                    border: Border.all(
                      color: _effectiveTheme.controlButtonBorderColor,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<double>(
                      value: _currentAspectRatio,
                      dropdownColor: _effectiveTheme.dropdownColor,
                      style: TextStyle(
                        color: _effectiveTheme.dropdownTextColor,
                        fontSize: 12,
                      ),
                      icon: Icon(
                        Icons.arrow_drop_down,
                        color: _effectiveTheme.dropdownIconColor,
                        size: 16,
                      ),
                      isExpanded: true,
                      items: [
                        DropdownMenuItem(
                          value: 0.0,
                          child: Text(widget.labels.freeRatioText),
                        ),
                        DropdownMenuItem(
                          value: 1.0,
                          child: Text(widget.labels.squareRatioText),
                        ),
                        DropdownMenuItem(
                          value: 4.0 / 3.0,
                          child: Text(widget.labels.standardRatioText),
                        ),
                        DropdownMenuItem(
                          value: 16.0 / 9.0,
                          child: Text(widget.labels.widescreenRatioText),
                        ),
                        DropdownMenuItem(
                          value: 3.0 / 4.0,
                          child: Text(widget.labels.portraitRatioText),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) _setAspectRatio(value);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  widget.labels.shapeText,
                  style: TextStyle(
                    color: _effectiveTheme.dropdownIconColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: _effectiveTheme.controlButtonColor,
                    border: Border.all(
                      color: _effectiveTheme.controlButtonBorderColor,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<CropOverlayType>(
                      value: _currentOverlayType,
                      dropdownColor: _effectiveTheme.dropdownColor,
                      style: TextStyle(
                        color: _effectiveTheme.dropdownTextColor,
                        fontSize: 12,
                      ),
                      icon: Icon(
                        Icons.arrow_drop_down,
                        color: _effectiveTheme.dropdownIconColor,
                        size: 16,
                      ),
                      isExpanded: true,
                      items: [
                        DropdownMenuItem(
                          value: CropOverlayType.rectangle,
                          child: Text(widget.labels.rectangleShapeText),
                        ),
                        DropdownMenuItem(
                          value: CropOverlayType.circle,
                          child: Text(widget.labels.circleShapeText),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _currentOverlayType = value);
                        }
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCropperArea() {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size area = constraints.biggest;
            if (!area.isEmpty && area != _cropAreaSize) {
              // Measure first, then re-layout once with the real crop area.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || area != constraints.biggest) return;
                setState(() => _cropAreaSize = area);
                _initializeCropBox();
              });
            }

            return Stack(
              children: [
                RepaintBoundary(
                  key: _cropperKey,
                  child: _buildImageViewport(area),
                ),
                widget.useDraggableCropper
                    ? _buildDraggableCropOverlay()
                    : _buildStaticCropOverlay(),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Black frame with the pannable / zoomable image.
  ///
  /// The image keeps its own aspect ratio: the decoded bitmap is contained in
  /// the frame, then rotated as a whole, so a portrait photo inside a landscape
  /// window is letterboxed instead of being stretched.
  Widget _buildImageViewport(Size area) {
    final bool hasBytes = _imageBytes != null && _imageBytes!.isNotEmpty;
    final bool failed = _imageBytes != null && _imageBytes!.isEmpty;
    final Size? imageSize = _rotatedImageSize;

    Widget content;
    if (hasBytes && imageSize != null) {
      final Rect display = CropGeometry.containRect(imageSize, area);
      content = SizedBox.expand(
        child: Center(
          child: SizedBox(
            width: display.width,
            height: display.height,
            child: RotatedBox(
              quarterTurns: _rotationTurns,
              child: Image(
                image: _imageProviderFor(_imageBytes!),
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) =>
                    _buildErrorState(widget.labels.errorLoadingImageText),
              ),
            ),
          ),
        ),
      );
    } else if (hasBytes) {
      // Pixel size unknown yet — let the widget size itself, still undistorted.
      content = Center(
        child: RotatedBox(
          quarterTurns: _rotationTurns,
          child: Image(
            image: _imageProviderFor(_imageBytes!),
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) =>
                _buildErrorState(widget.labels.errorLoadingImageText),
          ),
        ),
      );
    } else if (failed) {
      content = _buildErrorState(widget.labels.failedToLoadImageText);
    } else {
      content = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              widget.labels.loadingImageText,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.black,
      child: InteractiveViewer(
        transformationController: _transformationController,
        boundaryMargin: const EdgeInsets.all(20),
        maxScale: widget.maxScale,
        child: content,
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, color: Colors.red, size: 48),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildStaticCropOverlay() {
    if (_currentOverlayType == CropOverlayType.none) {
      return const SizedBox.shrink();
    }
    final Rect display = _displayedImageRect;
    return IgnorePointer(
      child: CustomPaint(
        painter: CropOverlayPainter(
          overlayType: _currentOverlayType,
          aspectRatio: _currentAspectRatio == 0 ? 1.0 : _currentAspectRatio,
          overlayColor: _effectiveTheme.overlayColor,
          borderColor: _effectiveTheme.cropBorderColor,
          gridColor: _effectiveTheme.gridColor,
          showGrid: _showGrid,
          contentRect: display.isEmpty ? null : display,
        ),
        child: Container(),
      ),
    );
  }

  Widget _buildDraggableCropOverlay() {
    if (_currentOverlayType == CropOverlayType.none) {
      return const SizedBox.shrink();
    }
    return GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: CustomPaint(
        painter: DraggableCropOverlayPainter(
          cropBox: _cropBox,
          overlayType: _currentOverlayType,
          overlayColor: _effectiveTheme.overlayColor,
          borderColor: _effectiveTheme.cropBorderColor,
          handleColor: _effectiveTheme.handleColor,
          gridColor: _effectiveTheme.gridColor,
          showGrid: _showGrid,
          isDragging: _isDragging,
          isResizing: _isResizing,
        ),
        child: Container(),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _effectiveTheme.toolbarColor,
        border: Border(
          top: BorderSide(color: _effectiveTheme.toolbarBorderColor),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildControlButton(
            icon: _showGrid ? Icons.grid_on : Icons.grid_off,
            label: widget.labels.gridButtonText,
            onPressed: _toggleGrid,
            isActive: _showGrid,
          ),
          _buildControlButton(
            icon: Icons.rotate_right,
            label: widget.labels.rotateButtonText,
            onPressed: _rotateImage,
          ),
          _buildControlButton(
            icon: Icons.refresh,
            label: widget.labels.resetButtonText,
            onPressed: _resetTransformation,
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool isActive = false,
  }) {
    final activeColor = _effectiveTheme.controlButtonActiveColor;
    final inactiveColor = _effectiveTheme.controlButtonTextColor;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: _effectiveTheme.controlButtonColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _effectiveTheme.controlButtonBorderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isActive ? activeColor : inactiveColor),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isActive ? activeColor : inactiveColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Crop box gestures ─────────────────────────────────────────────────────

  void _onPanStart(DragStartDetails details) {
    final pos = details.localPosition;
    _resizeHandle = _getResizeHandle(pos);
    if (_resizeHandle != -1) {
      _isResizing = true;
      _isDragging = false;
    } else if (_cropBox.contains(pos)) {
      _isDragging = true;
      _isResizing = false;
    } else {
      _isDragging = false;
      _isResizing = false;
    }
    _lastPanPoint = pos;
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final pos = details.localPosition;
    final delta = pos - _lastPanPoint;
    setState(() {
      if (_isResizing) {
        _resizeCropBox(delta);
      } else if (_isDragging) {
        _moveCropBox(delta);
      }
    });
    _lastPanPoint = pos;
  }

  void _onPanEnd(DragEndDetails _) {
    setState(() {
      _isDragging = false;
      _isResizing = false;
      _resizeHandle = -1;
    });
  }

  int _getResizeHandle(Offset point) {
    const s = 30.0;
    final handles = [
      Rect.fromCenter(center: _cropBox.topLeft, width: s, height: s),
      Rect.fromCenter(
        center: Offset(_cropBox.center.dx, _cropBox.top),
        width: s,
        height: s,
      ),
      Rect.fromCenter(center: _cropBox.topRight, width: s, height: s),
      Rect.fromCenter(
        center: Offset(_cropBox.right, _cropBox.center.dy),
        width: s,
        height: s,
      ),
      Rect.fromCenter(center: _cropBox.bottomRight, width: s, height: s),
      Rect.fromCenter(
        center: Offset(_cropBox.center.dx, _cropBox.bottom),
        width: s,
        height: s,
      ),
      Rect.fromCenter(center: _cropBox.bottomLeft, width: s, height: s),
      Rect.fromCenter(
        center: Offset(_cropBox.left, _cropBox.center.dy),
        width: s,
        height: s,
      ),
    ];
    for (int i = 0; i < handles.length; i++) {
      if (handles[i].contains(point)) return i;
    }
    return -1;
  }

  void _moveCropBox(Offset delta) {
    final nb = _cropBox.translate(delta.dx, delta.dy);
    final Rect bounds = _displayedImageRect;
    final double left = math.max(
      bounds.left,
      math.min(bounds.right - nb.width, nb.left),
    );
    final double top = math.max(
      bounds.top,
      math.min(bounds.bottom - nb.height, nb.top),
    );
    _cropBox = Rect.fromLTWH(left, top, nb.width, nb.height);
  }

  void _resizeCropBox(Offset delta) {
    double l = _cropBox.left,
        t = _cropBox.top,
        r = _cropBox.right,
        b = _cropBox.bottom;
    switch (_resizeHandle) {
      case 0:
        l += delta.dx;
        t += delta.dy;
        break;
      case 1:
        t += delta.dy;
        break;
      case 2:
        r += delta.dx;
        t += delta.dy;
        break;
      case 3:
        r += delta.dx;
        break;
      case 4:
        r += delta.dx;
        b += delta.dy;
        break;
      case 5:
        b += delta.dy;
        break;
      case 6:
        l += delta.dx;
        b += delta.dy;
        break;
      case 7:
        l += delta.dx;
        break;
    }

    if (_currentAspectRatio > 0) {
      final w = r - l, h = b - t;
      if (w / h != _currentAspectRatio) {
        if ((_resizeHandle >= 1 && _resizeHandle <= 2) || _resizeHandle == 5) {
          final nw = h * _currentAspectRatio;
          final cx = (l + r) / 2;
          l = cx - nw / 2;
          r = cx + nw / 2;
        } else {
          final nh = w / _currentAspectRatio;
          final cy = (t + b) / 2;
          t = cy - nh / 2;
          b = cy + nh / 2;
        }
      }
    }

    const minSize = 50.0;
    if (r - l < minSize) {
      if (_resizeHandle == 0 || _resizeHandle == 6 || _resizeHandle == 7) {
        l = r - minSize;
      } else {
        r = l + minSize;
      }
    }
    if (b - t < minSize) {
      if (_resizeHandle == 0 || _resizeHandle == 1 || _resizeHandle == 2) {
        t = b - minSize;
      } else {
        b = t + minSize;
      }
    }

    final Rect bounds = _displayedImageRect;
    _cropBox = Rect.fromLTRB(
      math.max(bounds.left, l),
      math.max(bounds.top, t),
      math.min(bounds.right, r),
      math.min(bounds.bottom, b),
    );
  }

  // ── Controls ─────────────────────────────────────────────────────────────

  void _setAspectRatio(double ratio) {
    setState(() {
      _currentAspectRatio = ratio;
      _cropBox = _initialCropBox();
    });
  }

  void _toggleGrid() {
    setState(() => _showGrid = !_showGrid);
    if (!kIsWeb) HapticFeedback.lightImpact();
  }

  void _rotateImage() {
    setState(() {
      // The displayed image changes aspect after rotation, so re-fit the box.
      _rotationTurns = (_rotationTurns + 1) % 4;
      _cropBox = _initialCropBox();
    });
    if (!kIsWeb) HapticFeedback.lightImpact();
  }

  void _resetTransformation() {
    _transformationController.value = Matrix4.identity();
    setState(() {
      _rotationTurns = 0;
      _cropBox = _initialCropBox();
    });
    if (!kIsWeb) HapticFeedback.lightImpact();
  }

  // ── Crop action ───────────────────────────────────────────────────────────

  Future<void> _cropImage() async {
    try {
      setState(() => _isCropping = true);
      final cropResult = await _performCropWithResult();
      if (cropResult.isNotEmpty) {
        if (widget.onCropCompleted != null && cropResult.hasBytes) {
          widget.onCropCompleted!.call(cropResult.bytes!);
        }
        widget.onCropCompletedWithResult?.call(cropResult);
        if (mounted) Navigator.of(context).pop(cropResult);
      } else {
        throw Exception('Cropping returned empty result');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to crop image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCropping = false);
    }
  }

  /// Crop box expressed as a normalised rectangle of the rotated image, so
  /// pan / zoom / letterboxing in the preview are all honoured.
  Rect? get _normalizedCropRect => CropGeometry.cropBoxToNormalizedSource(
    cropBox: _cropBox,
    displayRect: _displayedImageRect,
    transform: _transformationController.value,
  );

  Future<CropResult> _performCropWithResult() async {
    final Size imageSize = _rotatedImageSize ?? Size.zero;
    final Rect? normalized = _normalizedCropRect;

    // ── Native path ───────────────────────────────────────────────────────
    if (!kIsWeb) {
      final srcPath = _originalFilePath;
      if (srcPath != null && normalized != null && !imageSize.isEmpty) {
        try {
          if (!mounted) return const CropResult();
          // The plug-ins map container coordinates with BoxFit.contain math, so
          // feed them the crop rect inside a container that has the same aspect
          // ratio as the rotated image: offsets become 0 and the mapping is
          // exact.
          final Rect containerRect = CropGeometry.normalizedToContainerRect(
            normalized: normalized,
            rotatedImageSize: imageSize,
            container: imageSize,
          );
          final croppedPath = await ImagePickerMaster.instance.cropImageNative(
            path: srcPath,
            cropX: containerRect.left,
            cropY: containerRect.top,
            cropW: containerRect.width,
            cropH: containerRect.height,
            containerW: imageSize.width,
            containerH: imageSize.height,
            rotation: (_rotationTurns % 4) * 90,
            quality: 85,
            format: _effectiveFormat.nativeKey,
            maxSize: 1200,
          );

          if (croppedPath != null && croppedPath.isNotEmpty) {
            switch (widget.outputType) {
              case OutputType.file:
                return CropResult.file(croppedPath);
              case OutputType.bytes:
              case OutputType.both:
                final bytes =
                    await readBytesFromPath(croppedPath) ?? Uint8List(0);
                return widget.outputType == OutputType.bytes
                    ? CropResult.bytes(bytes)
                    : CropResult.both(bytes: bytes, filePath: croppedPath);
            }
          }
        } catch (_) {
          // fall through to Dart isolate
        }
      }
    }

    // ── Dart isolate fallback (web or native failed) ──────────────────────
    final bytes = _imageBytes;
    if (bytes == null || bytes.isEmpty) return const CropResult();
    if (!mounted) return const CropResult();

    final Rect? fallbackRect = normalized;
    final Uint8List cropped = await compute(
      _cropImageIsolate,
      <String, dynamic>{
        'bytes': bytes,
        'rotationTurns': _rotationTurns,
        'useDraggable': widget.useDraggableCropper,
        'aspectRatio': _currentAspectRatio,
        'isCircle': _currentOverlayType == CropOverlayType.circle,
        'cropBox': fallbackRect == null
            ? null
            : <double>[
                fallbackRect.left,
                fallbackRect.top,
                fallbackRect.width,
                fallbackRect.height,
              ],
      },
    );

    switch (widget.outputType) {
      case OutputType.bytes:
        return CropResult.bytes(cropped);
      case OutputType.file:
        final path = await _saveToTempFilePath(cropped);
        return CropResult.file(path ?? '');
      case OutputType.both:
        final path = await _saveToTempFilePath(cropped);
        return CropResult.both(bytes: cropped, filePath: path);
    }
  }

  Future<String?> _saveToTempFilePath(Uint8List bytes) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'cropped_image_$timestamp.${_effectiveFormat.extension}';
    return saveToTempFile(bytes, fileName);
  }
}

// ── Top-level isolate functions ───────────────────────────────────────────────

/// Downsamples large images before display in the cropper.
/// Runs via [compute] so the UI thread stays free.
Uint8List _compressImageBytesIsolate(Uint8List originalBytes) {
  try {
    final img.Image? decoded = img.decodeImage(originalBytes);
    if (decoded == null) return originalBytes;
    if (decoded.width <= 1024 && decoded.height <= 1024) return originalBytes;

    const double target = 1024.0;
    final double maxDim = math.max(decoded.width, decoded.height).toDouble();
    final double ratio = target / maxDim;

    final img.Image resized = img.copyResize(
      decoded,
      width: (decoded.width * ratio).round(),
      height: (decoded.height * ratio).round(),
      interpolation: img.Interpolation.nearest,
    );
    return Uint8List.fromList(img.encodeJpg(resized, quality: 75));
  } catch (_) {
    return originalBytes;
  }
}

/// Dart isolate fallback for crop+encode (used on web or when native fails).
Future<Uint8List> _cropImageIsolate(Map<String, dynamic> args) async {
  final Uint8List bytes = args['bytes'] as Uint8List;
  final int rotationTurns = args['rotationTurns'] as int;
  final bool useDraggable = args['useDraggable'] as bool;
  final double aspectRatio = (args['aspectRatio'] as num).toDouble();
  final bool isCircle = args['isCircle'] as bool;
  final List<dynamic>? box = args['cropBox'] as List<dynamic>?;

  // Decode
  img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes);
    if (decoded == null) throw StateError('decode failed');
  } catch (_) {
    try {
      decoded = img.decodeJpg(bytes);
    } catch (_) {
      decoded = img.decodePng(bytes);
    }
  }
  if (decoded == null) throw StateError('all decode attempts failed');

  // Resize to max 800px for speed
  img.Image original;
  const int maxDim = 800;
  if (decoded.width > maxDim || decoded.height > maxDim) {
    final double scale = maxDim / math.max(decoded.width, decoded.height);
    original = img.copyResize(
      decoded,
      width: (decoded.width * scale).round(),
      height: (decoded.height * scale).round(),
      interpolation: img.Interpolation.nearest,
    );
  } else {
    original = decoded;
  }

  // Rotation
  for (int i = 0; i < (rotationTurns % 4); i++) {
    original = img.copyRotate(original, angle: 90);
  }

  // Crop rect. `box` is a normalised rect of the rotated image, so the preview's
  // pan / zoom / letterboxing are already baked in — a plain proportional map.
  double srcLeft, srcTop, srcWidth, srcHeight;
  if (useDraggable && box != null) {
    srcLeft = (box[0] as num).toDouble() * original.width;
    srcTop = (box[1] as num).toDouble() * original.height;
    srcWidth = (box[2] as num).toDouble() * original.width;
    srcHeight = (box[3] as num).toDouble() * original.height;
  } else {
    double cw, ch;
    if (aspectRatio == 0) {
      cw = original.width * 0.8;
      ch = original.height * 0.8;
    } else if (aspectRatio >= 1) {
      cw = original.width * 0.8;
      ch = cw / aspectRatio;
      if (ch > original.height * 0.8) {
        ch = original.height * 0.8;
        cw = ch * aspectRatio;
      }
    } else {
      ch = original.height * 0.8;
      cw = ch * aspectRatio;
      if (cw > original.width * 0.8) {
        cw = original.width * 0.8;
        ch = cw / aspectRatio;
      }
    }
    srcWidth = cw;
    srcHeight = ch;
    srcLeft = (original.width - cw) / 2;
    srcTop = (original.height - ch) / 2;
  }

  srcLeft = srcLeft.clamp(0.0, original.width.toDouble());
  srcTop = srcTop.clamp(0.0, original.height.toDouble());
  srcWidth = srcWidth.clamp(1.0, original.width.toDouble() - srcLeft);
  srcHeight = srcHeight.clamp(1.0, original.height.toDouble() - srcTop);

  final img.Image cropped = img.copyCrop(
    original,
    x: srcLeft.round(),
    y: srcTop.round(),
    width: srcWidth.round(),
    height: srcHeight.round(),
  );

  // Circle mask
  if (isCircle) {
    final int w = cropped.width, h = cropped.height;
    final double r = math.min(w, h) / 2.0;
    final double cx = w / 2.0, cy = h / 2.0;
    final int minY = math.max(0, (cy - r).floor());
    final int maxY = math.min(h - 1, (cy + r).ceil());
    for (int y = minY; y <= maxY; y++) {
      final double dy = y - cy;
      final double maxDx = math.sqrt(r * r - dy * dy);
      final int minX = math.max(0, (cx - maxDx).floor());
      final int maxX = math.min(w - 1, (cx + maxDx).ceil());
      for (int x = 0; x < minX; x++) {
        cropped.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
      }
      for (int x = maxX + 1; x < w; x++) {
        cropped.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
      }
    }
    for (int y = 0; y < minY; y++) {
      for (int x = 0; x < cropped.width; x++) {
        cropped.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
      }
    }
    for (int y = maxY + 1; y < h; y++) {
      for (int x = 0; x < cropped.width; x++) {
        cropped.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
      }
    }
  }

  // Encode
  return Uint8List.fromList(
    isCircle
        ? img.encodePng(cropped, level: 0)
        : img.encodeJpg(cropped, quality: 85),
  );
}
