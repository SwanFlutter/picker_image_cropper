import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:picker_image_cropper/picker_image_cropper.dart';

/// Minimal stand-in for PickedFile/XFile that exposes only in-memory bytes,
/// so the cropper never touches the file system in the test zone.
class _BytesOnly {
  _BytesOnly(this.bytes);
  final Uint8List bytes;
}

Uint8List _makePng(int width, int height) {
  final img.Image image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(30, 60, 120));
  for (int y = 0; y < height; y += 40) {
    for (int x = 0; x < width; x += 40) {
      for (int dy = 0; dy < 20 && y + dy < height; dy++) {
        for (int dx = 0; dx < 20 && x + dx < width; dx++) {
          image.setPixelRgb(x + dx, y + dy, 240, 200, 40);
        }
      }
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

/// Loads the cropper with a given image and lets decoding finish.
Future<void> _pumpCropper(
  WidgetTester tester,
  Uint8List bytes, {
  required Size window,
}) async {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.runAsync(() async {
    await tester.pumpWidget(
      MaterialApp(home: ModernImageCropper(imageFile: _BytesOnly(bytes))),
    );
    // Real decoding happens off the fake async zone.
    await Future<void>.delayed(const Duration(milliseconds: 800));
  });
  // Bounded pumps: the spinner animates forever, so pumpAndSettle would hang.
  for (int i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The size the (rotated) image is laid out into.
Size? _displayedImageSize(WidgetTester tester) {
  final Finder rotated = find.byType(RotatedBox);
  if (rotated.evaluate().isEmpty) return null;
  final RenderObject ro = tester.renderObject(rotated.first);
  return ro.paintBounds.size;
}

void main() {
  testWidgets('4:1 image stays 4:1 in a portrait window (no stretch)', (
    WidgetTester tester,
  ) async {
    await _pumpCropper(
      tester,
      _makePng(800, 200),
      window: const Size(420, 900),
    );

    final Size? shown = _displayedImageSize(tester);
    expect(shown, isNotNull, reason: 'image should be laid out by now');
    expect(
      shown!.width / shown.height,
      closeTo(4.0, 0.05),
      reason: 'wide image was squashed instead of letterboxed',
    );
    expect(shown.width, lessThanOrEqualTo(420));
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('1:3 image stays 1:3 in a wide window (no stretch)', (
    WidgetTester tester,
  ) async {
    await _pumpCropper(
      tester,
      _makePng(300, 900),
      window: const Size(1200, 700),
    );

    final Size? shown = _displayedImageSize(tester);
    expect(shown, isNotNull);
    expect(
      shown!.width / shown.height,
      closeTo(1 / 3, 0.02),
      reason: 'portrait image was pulled wide instead of letterboxed',
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('preview decodes with ResizeImagePolicy.fit', (
    WidgetTester tester,
  ) async {
    await _pumpCropper(
      tester,
      _makePng(640, 160),
      window: const Size(900, 700),
    );

    final Iterable<Image> images = tester.widgetList<Image>(find.byType(Image));
    expect(images, isNotEmpty, reason: 'preview Image widget missing');

    bool sawFitProvider = false;
    for (final Image image in images) {
      if (image.image is ResizeImage) {
        // `exact` would decode the bitmap into the viewport's box and distort it.
        expect((image.image as ResizeImage).policy, ResizeImagePolicy.fit);
        sawFitProvider = true;
      }
      expect(image.fit, BoxFit.contain);
    }
    expect(sawFitProvider, isTrue);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
