import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker_master/image_picker_master.dart';

import '../enums/crop_overlay_type.dart';
import '../enums/output_format.dart';
import '../enums/output_type.dart';
import '../models/crop_aspect_ratio.dart';
import '../models/crop_result.dart';
import '../models/cropper_labels.dart';
import '../themes/cropper_theme.dart';
import 'modern_image_cropper.dart';

/// Callback for when image picking/cropping is completed with both file path and Uint8List
typedef OnImagePickerCompleted = void Function(
  String? filePath,
  Uint8List? bytes,
);

/// Callback for when image picking/cropping is completed with file path only
typedef OnFilePickerCompleted = void Function(String filePath);

/// Callback for when image picking/cropping is completed with Uint8List only
typedef OnBytesPickerCompleted = void Function(Uint8List bytes);

/// Main widget for image picking and cropping
class ImagePickerCropper extends StatefulWidget {
  final CropperTheme? theme;
  final CropAspectRatio? aspectRatio;
  final CropOverlayType overlayType;
  final bool showGrid;
  final double maxScale;
  final Function(Uint8List)? onCropCompleted;
  final OnImagePickerCompleted? onImagePickerCompleted;
  final VoidCallback? onCancelled;
  final bool useDraggableCropper;
  final CropperLabels labels;

  const ImagePickerCropper({
    super.key,
    this.theme,
    this.aspectRatio,
    this.overlayType = CropOverlayType.rectangle,
    this.showGrid = true,
    this.maxScale = 3.0,
    this.onCropCompleted,
    this.onImagePickerCompleted,
    this.onCancelled,
    this.useDraggableCropper = true,
    this.labels = const CropperLabels(),
  });

  @override
  State<ImagePickerCropper> createState() => _ImagePickerCropperState();

  // ---------------------------------------------------------------------------
  // Internal helper
  // ---------------------------------------------------------------------------
  static Future<CropResult?> _pushCropper(
    BuildContext context, {
    required PickedFile pickedFile,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputType outputType = OutputType.both,
    OutputFormat outputFormat = OutputFormat.jpeg,
    CropperLabels labels = const CropperLabels(),
  }) async {
    if (!context.mounted) return null;

    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => ModernImageCropper(
          imageFile: pickedFile,
          theme: theme,
          aspectRatio: aspectRatio?.aspectRatio ?? 1.0,
          overlayType: overlayType,
          showGrid: showGrid,
          maxScale: maxScale,
          useDraggableCropper: useDraggableCropper,
          outputType: outputType,
          outputFormat: outputFormat,
          labels: labels,
        ),
      ),
    );

    if (result is CropResult) return result;
    if (result is Uint8List) return CropResult.bytes(result);
    return null;
  }

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Pick from gallery or camera and then crop.
  static Future<CropResult?> pickAndCrop({
    required BuildContext context,
    bool fromCamera = false,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputType outputType = OutputType.both,
    OutputFormat outputFormat = OutputFormat.jpeg,
    CropperLabels labels = const CropperLabels(),
    bool allowCompression = false,
    int compressionQuality = 85,
  }) async {
    try {
      debugPrint(
        '[PickerCropper] ⏱ pickAndCrop START — fromCamera: $fromCamera',
      );
      final t0 = DateTime.now();

      final PickedFile? picked = fromCamera
          ? await ImagePickerMaster.instance.capturePhoto(
              allowCompression: allowCompression,
              compressionQuality: compressionQuality,
              withData: kIsWeb,
            )
          : await ImagePickerMaster.instance.pickImage(
              allowCompression: allowCompression,
              compressionQuality: compressionQuality,
              withData: kIsWeb,
            );

      final pickMs = DateTime.now().difference(t0).inMilliseconds;
      debugPrint(
        '[PickerCropper] ✅ image picked: $pickMs ms'
        ' | path: ${picked?.path}'
        ' | size: ${picked?.size} bytes'
        ' | bytes field null: ${picked?.bytes == null}',
      );

      if (picked == null || !context.mounted) return null;

      debugPrint('[PickerCropper] ▶ pushing cropper screen…');
      final result = await _pushCropper(
        context,
        pickedFile: picked,
        theme: theme,
        aspectRatio: aspectRatio,
        overlayType: overlayType,
        showGrid: showGrid,
        maxScale: maxScale,
        useDraggableCropper: useDraggableCropper,
        outputType: outputType,
        outputFormat: outputFormat,
        labels: labels,
      );
      debugPrint(
        '[PickerCropper] ⏱ pickAndCrop DONE — total: ${DateTime.now().difference(t0).inMilliseconds} ms',
      );
      return result;
    } catch (e) {
      debugPrint('pickAndCrop error: $e');
      return null;
    }
  }

  /// [pickAndCrop] with callbacks.
  static Future<void> pickAndCropWithCallback({
    required BuildContext context,
    bool fromCamera = false,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputFormat outputFormat = OutputFormat.jpeg,
    CropperLabels labels = const CropperLabels(),
    OnImagePickerCompleted? onCompleted,
    OnFilePickerCompleted? onFileCompleted,
    OnBytesPickerCompleted? onBytesCompleted,
  }) async {
    try {
      final result = await pickAndCrop(
        context: context,
        fromCamera: fromCamera,
        theme: theme,
        aspectRatio: aspectRatio,
        overlayType: overlayType,
        showGrid: showGrid,
        maxScale: maxScale,
        useDraggableCropper: useDraggableCropper,
        outputType: OutputType.both,
        outputFormat: outputFormat,
        labels: labels,
      );
      if (result == null) return;
      onCompleted?.call(result.filePath, result.bytes);
      if (result.filePath != null) onFileCompleted?.call(result.filePath!);
      if (result.bytes != null) onBytesCompleted?.call(result.bytes!);
    } catch (e) {
      debugPrint('pickAndCropWithCallback error: $e');
    }
  }

  /// Pick from gallery and crop.
  static Future<CropResult?> pickFromGalleryAndCrop({
    required BuildContext context,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputType outputType = OutputType.both,
    OutputFormat outputFormat = OutputFormat.jpeg,
  }) => pickAndCrop(
    context: context,
    fromCamera: false,
    theme: theme,
    aspectRatio: aspectRatio,
    overlayType: overlayType,
    showGrid: showGrid,
    maxScale: maxScale,
    useDraggableCropper: useDraggableCropper,
    outputType: outputType,
    outputFormat: outputFormat,
  );

  /// Capture from camera and crop.
  static Future<CropResult?> capturePhoto({
    required BuildContext context,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputType outputType = OutputType.both,
    OutputFormat outputFormat = OutputFormat.jpeg,
    bool allowCompression = true,
    int compressionQuality = 85,
    bool withData = true,
  }) async {
    try {
      final PickedFile? picked = await ImagePickerMaster.instance.capturePhoto(
        allowCompression: allowCompression,
        compressionQuality: compressionQuality,
        withData: withData || kIsWeb,
      );
      if (picked == null || !context.mounted) return null;

      return await _pushCropper(
        context,
        pickedFile: picked,
        theme: theme,
        aspectRatio: aspectRatio,
        overlayType: overlayType,
        showGrid: showGrid,
        maxScale: maxScale,
        useDraggableCropper: useDraggableCropper,
        outputType: outputType,
        outputFormat: outputFormat,
      );
    } catch (e) {
      debugPrint('capturePhoto error: $e');
      return null;
    }
  }

  /// Alias for [capturePhoto].
  static Future<CropResult?> captureAndCrop({
    required BuildContext context,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputType outputType = OutputType.both,
    OutputFormat outputFormat = OutputFormat.jpeg,
    bool allowCompression = true,
    int compressionQuality = 85,
  }) => capturePhoto(
    context: context,
    theme: theme,
    aspectRatio: aspectRatio,
    overlayType: overlayType,
    showGrid: showGrid,
    maxScale: maxScale,
    useDraggableCropper: useDraggableCropper,
    outputType: outputType,
    outputFormat: outputFormat,
    allowCompression: allowCompression,
    compressionQuality: compressionQuality,
  );

  /// Crop an existing image by its file path.
  static Future<CropResult?> cropImage({
    required BuildContext context,
    required String imagePath,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputType outputType = OutputType.both,
    OutputFormat outputFormat = OutputFormat.jpeg,
  }) async {
    try {
      if (!context.mounted) return null;

      final result = await Navigator.of(context).push<dynamic>(
        MaterialPageRoute(
          builder: (_) => ModernImageCropper(
            imageFile: imagePath,
            theme: theme,
            aspectRatio: aspectRatio?.aspectRatio ?? 1.0,
            overlayType: overlayType,
            showGrid: showGrid,
            maxScale: maxScale,
            useDraggableCropper: useDraggableCropper,
            outputType: outputType,
            outputFormat: outputFormat,
          ),
        ),
      );

      if (result is CropResult) return result;
      if (result is Uint8List) return CropResult.bytes(result);
      return null;
    } catch (e) {
      debugPrint('cropImage error: $e');
      return null;
    }
  }

  /// [cropImage] with callbacks.
  static Future<void> cropImageWithCallback({
    required BuildContext context,
    required String imagePath,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputFormat outputFormat = OutputFormat.jpeg,
    OnImagePickerCompleted? onCompleted,
    OnFilePickerCompleted? onFileCompleted,
    OnBytesPickerCompleted? onBytesCompleted,
  }) async {
    try {
      final result = await cropImage(
        context: context,
        imagePath: imagePath,
        theme: theme,
        aspectRatio: aspectRatio,
        overlayType: overlayType,
        showGrid: showGrid,
        maxScale: maxScale,
        useDraggableCropper: useDraggableCropper,
        outputType: OutputType.both,
        outputFormat: outputFormat,
      );
      if (result == null) return;
      onCompleted?.call(result.filePath, result.bytes);
      if (result.filePath != null) onFileCompleted?.call(result.filePath!);
      if (result.bytes != null) onBytesCompleted?.call(result.bytes!);
    } catch (e) {
      debugPrint('cropImageWithCallback error: $e');
    }
  }

  /// [cropImage] returning a [CropResult] — named alias.
  static Future<CropResult?> cropImageWithResult({
    required BuildContext context,
    required String imagePath,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputType outputType = OutputType.both,
    OutputFormat outputFormat = OutputFormat.jpeg,
  }) => cropImage(
    context: context,
    imagePath: imagePath,
    theme: theme,
    aspectRatio: aspectRatio,
    overlayType: overlayType,
    showGrid: showGrid,
    maxScale: maxScale,
    useDraggableCropper: useDraggableCropper,
    outputType: outputType,
    outputFormat: outputFormat,
  );

  /// [pickAndCrop] returning a [CropResult] — named alias.
  static Future<CropResult?> pickAndCropWithResult({
    required BuildContext context,
    bool fromCamera = false,
    CropperTheme? theme,
    CropAspectRatio? aspectRatio,
    CropOverlayType overlayType = CropOverlayType.rectangle,
    bool showGrid = true,
    double maxScale = 3.0,
    bool useDraggableCropper = true,
    OutputType outputType = OutputType.both,
    OutputFormat outputFormat = OutputFormat.jpeg,
  }) => pickAndCrop(
    context: context,
    fromCamera: fromCamera,
    theme: theme,
    aspectRatio: aspectRatio,
    overlayType: overlayType,
    showGrid: showGrid,
    maxScale: maxScale,
    useDraggableCropper: useDraggableCropper,
    outputType: outputType,
    outputFormat: outputFormat,
  );
}

// ---------------------------------------------------------------------------
// Stateful widget implementation (legacy widget-based usage)
// ---------------------------------------------------------------------------

class _ImagePickerCropperState extends State<ImagePickerCropper> {
  @override
  Widget build(BuildContext context) {
    Widget scaffold = Scaffold(
      backgroundColor:
          widget.theme?.backgroundColor ?? CropperTheme.dark.backgroundColor,
      appBar: AppBar(
        backgroundColor:
            widget.theme?.appBarColor ?? CropperTheme.dark.appBarColor,
        foregroundColor:
            widget.theme?.appBarForegroundColor ??
            CropperTheme.dark.appBarForegroundColor,
        title: const Text('Select Image'),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_outlined,
              size: 100,
              color:
                  widget.theme?.dropdownIconColor ??
                  CropperTheme.dark.dropdownIconColor,
            ),
            const SizedBox(height: 32),
            Text(
              'Choose an image to crop',
              style: TextStyle(
                fontSize: 18,
                color:
                    widget.theme?.dropdownTextColor ??
                    CropperTheme.dark.dropdownTextColor,
              ),
            ),
            const SizedBox(height: 48),
            _buildPickerButton(
              icon: Icons.photo_library,
              label: 'Gallery',
              onPressed: () => _pickImage(false),
            ),
            const SizedBox(height: 16),
            _buildPickerButton(
              icon: Icons.camera_alt,
              label: 'Camera',
              onPressed: () => _pickImage(true),
            ),
          ],
        ),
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

  Widget _buildPickerButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    final theme = widget.theme ?? CropperTheme.dark;
    return SizedBox(
      width: 200,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.controlButtonColor,
          foregroundColor: theme.controlButtonTextColor,
          side: BorderSide(color: theme.controlButtonBorderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  Future<void> _pickImage(bool fromCamera) async {
    try {
      final PickedFile? picked = fromCamera
          ? await ImagePickerMaster.instance.capturePhoto(withData: kIsWeb)
          : await ImagePickerMaster.instance.pickImage(withData: kIsWeb);

      if (picked == null || !mounted) return;

      final result = await Navigator.of(context).push<dynamic>(
        MaterialPageRoute(
          builder: (_) => ModernImageCropper(
            imageFile: picked,
            theme: widget.theme,
            aspectRatio: widget.aspectRatio?.aspectRatio ?? 1.0,
            overlayType: widget.overlayType,
            showGrid: widget.showGrid,
            maxScale: widget.maxScale,
            useDraggableCropper: widget.useDraggableCropper,
            outputType: OutputType.bytes,
            outputFormat: OutputFormat.jpeg,
          ),
        ),
      );

      Uint8List? bytes;
      if (result is CropResult) {
        bytes = result.bytes;
      } else if (result is Uint8List) {
        bytes = result;
      }

      if (bytes != null) {
        widget.onCropCompleted?.call(bytes);
        if (mounted) Navigator.of(context).pop(bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
