import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picker_image_cropper/picker_image_cropper.dart';

void main() {
  group('CropAspectRatio Tests', () {
    test('CropAspectRatio factory constructors and properties', () {
      final free = CropAspectRatio.free();
      expect(free.isFree, isTrue);
      expect(free.aspectRatio, 0.0);
      expect(free.displayName, 'Free');

      final square = CropAspectRatio.square();
      expect(square.isFree, isFalse);
      expect(square.aspectRatio, 1.0);
      expect(square.displayName, '1:1');

      final standard = CropAspectRatio.standard();
      expect(standard.aspectRatio, 4 / 3);
      expect(standard.displayName, '4:3');

      final widescreen = CropAspectRatio.widescreen();
      expect(widescreen.aspectRatio, 16 / 9);
      expect(widescreen.displayName, '16:9');

      final photo = CropAspectRatio.photo();
      expect(photo.aspectRatio, 3 / 2);
      expect(photo.displayName, '3:2');

      final portrait = CropAspectRatio.portrait();
      expect(portrait.aspectRatio, 3 / 4);
      expect(portrait.displayName, '3:4');

      final custom = CropAspectRatio(ratioX: 5, ratioY: 2);
      expect(custom.aspectRatio, 2.5);
      expect(custom.displayName, '5:2');
    });

    test('CropAspectRatio equality and hashCode', () {
      const ratio1 = CropAspectRatio(ratioX: 4, ratioY: 3);
      const ratio2 = CropAspectRatio(ratioX: 4, ratioY: 3);
      const ratio3 = CropAspectRatio(ratioX: 1, ratioY: 1);

      expect(ratio1, equals(ratio2));
      expect(ratio1.hashCode, equals(ratio2.hashCode));
      expect(ratio1, isNot(equals(ratio3)));
    });
  });

  group('CropResult Tests', () {
    test('CropResult default and named constructors', () {
      const emptyResult = CropResult();
      expect(emptyResult.isEmpty, isTrue);
      expect(emptyResult.isNotEmpty, isFalse);
      expect(emptyResult.hasBytes, isFalse);
      expect(emptyResult.hasFile, isFalse);
      expect(emptyResult.bytesSize, 0);

      final bytesData = Uint8List.fromList([1, 2, 3, 4]);
      final bytesResult = CropResult.bytes(bytesData);
      expect(bytesResult.isEmpty, isFalse);
      expect(bytesResult.isNotEmpty, isTrue);
      expect(bytesResult.hasBytes, isTrue);
      expect(bytesResult.hasFile, isFalse);
      expect(bytesResult.bytesSize, 4);
      expect(bytesResult.bytes, bytesData);

      const fileResult = CropResult.file('/path/to/image.jpg');
      expect(fileResult.isEmpty, isFalse);
      expect(fileResult.isNotEmpty, isTrue);
      expect(fileResult.hasBytes, isFalse);
      expect(fileResult.hasFile, isTrue);
      expect(fileResult.hasFilePath, isTrue);
      expect(fileResult.actualFilePath, '/path/to/image.jpg');

      final bothResult = CropResult.both(
        bytes: bytesData,
        filePath: '/path/to/image.jpg',
      );
      expect(bothResult.hasBytes, isTrue);
      expect(bothResult.hasFile, isTrue);
      expect(bothResult.bytesSize, 4);
      expect(bothResult.actualFilePath, '/path/to/image.jpg');
    });

    test('CropResult toMap, toString, and equality', () {
      final bytesData = Uint8List.fromList([1, 2]);
      final result1 = CropResult.both(bytes: bytesData, filePath: '/test.jpg');
      final result2 = CropResult.both(bytes: bytesData, filePath: '/test.jpg');
      const result3 = CropResult.file('/test.jpg');

      expect(result1, equals(result2));
      expect(result1, isNot(equals(result3)));

      final map = result1.toMap();
      expect(map['hasBytes'], isTrue);
      expect(map['bytesSize'], 2);
      expect(map['hasFile'], isTrue);
      expect(map['filePath'], '/test.jpg');

      expect(result1.toString(), contains('bytes: 2 bytes'));
      expect(result1.toString(), contains('filePath: /test.jpg'));
    });
  });

  group('CropperLabels Tests', () {
    test('Default and localized labels', () {
      const defaultLabels = CropperLabels();
      expect(defaultLabels.cropImageTitle, 'Crop Image');
      expect(defaultLabels.cropButtonText, 'Crop');

      expect(CropperLabels.persian.cropImageTitle, 'برش تصویر');
      expect(CropperLabels.arabic.cropImageTitle, 'قص الصورة');
      expect(CropperLabels.spanish.cropImageTitle, 'Recortar Imagen');
      expect(CropperLabels.french.cropImageTitle, 'Recadrer l\'image');
      expect(CropperLabels.german.cropImageTitle, 'Bild zuschneiden');
    });
  });

  group('CropperTheme Tests', () {
    test('Theme presets', () {
      const darkTheme = CropperTheme.dark;
      expect(darkTheme.backgroundColor, const Color(0xFF1A1A1A));

      const lightTheme = CropperTheme.light;
      expect(lightTheme.backgroundColor, Colors.white);

      const blueTheme = CropperTheme.blue;
      expect(blueTheme.backgroundColor, const Color(0xFF0D1B2A));
    });
  });

  group('CropGeometry Tests (aspect-ratio / no-stretch regressions)', () {
    test('containRect keeps the image aspect ratio (no stretching)', () {
      // Portrait image inside a landscape viewport: letterboxed, not squashed.
      final portrait = CropGeometry.containRect(
        const Size(1000, 2000),
        const Size(800, 400),
      );
      expect(portrait.height, closeTo(400, 0.001));
      expect(portrait.width, closeTo(200, 0.001));
      expect(portrait.center, const Offset(400, 200));
      expect(portrait.width / portrait.height, closeTo(0.5, 1e-9));

      // Landscape image inside a portrait viewport.
      final landscape = CropGeometry.containRect(
        const Size(1600, 900),
        const Size(300, 600),
      );
      expect(landscape.width, closeTo(300, 0.001));
      expect(landscape.height, closeTo(168.75, 0.001));
      expect(landscape.width / landscape.height, closeTo(16 / 9, 1e-9));

      // Exact fit is a no-op.
      final exact = CropGeometry.containRect(
        const Size(400, 300),
        const Size(400, 300),
      );
      expect(exact, const Rect.fromLTWH(0, 0, 400, 300));
    });

    test('swapped accounts for quarter-turn rotation', () {
      const Size pixels = Size(1000, 500);
      expect(CropGeometry.swapped(pixels, 0), pixels);
      expect(CropGeometry.swapped(pixels, 1), const Size(500, 1000));
      expect(CropGeometry.swapped(pixels, 2), pixels);
      expect(CropGeometry.swapped(pixels, 3), const Size(500, 1000));
    });

    test('cropBoxToNormalizedSource maps identity transform', () {
      // Displayed image fills the whole 800x600 area.
      final Rect? normalized = CropGeometry.cropBoxToNormalizedSource(
        cropBox: const Rect.fromLTWH(200, 150, 400, 300),
        displayRect: const Rect.fromLTWH(0, 0, 800, 600),
        transform: Matrix4.identity(),
      );
      expect(normalized, isNotNull);
      expect(normalized!.left, closeTo(0.25, 1e-9));
      expect(normalized.top, closeTo(0.25, 1e-9));
      expect(normalized.right, closeTo(0.75, 1e-9));
      expect(normalized.bottom, closeTo(0.75, 1e-9));
    });

    test('cropBoxToNormalizedSource rescales with pan/zoom', () {
      // Zoom 2x maps the box onto half as much of the source in each axis.
      final Rect? zoomed = CropGeometry.cropBoxToNormalizedSource(
        cropBox: const Rect.fromLTWH(200, 150, 400, 300),
        displayRect: const Rect.fromLTWH(0, 0, 800, 600),
        transform: Matrix4.identity()..scaleByDouble(2, 2, 1, 1),
      );
      expect(zoomed, isNotNull);
      expect(zoomed!.width, closeTo(0.25, 1e-9));
      expect(zoomed.height, closeTo(0.25, 1e-9));

      // Panning the child up/left by 400,300 puts the viewport's top-left over
      // the source's midpoint, so a box at the top-left covers 0.5..1.0.
      final Rect? panned = CropGeometry.cropBoxToNormalizedSource(
        cropBox: const Rect.fromLTWH(0, 0, 400, 300),
        displayRect: const Rect.fromLTWH(0, 0, 800, 600),
        transform: Matrix4.identity()..translateByDouble(-400, -300, 0, 1),
      );
      expect(panned, isNotNull);
      expect(panned!.left, closeTo(0.5, 1e-9));
      expect(panned.top, closeTo(0.5, 1e-9));
      expect(panned.right, closeTo(1.0, 1e-9));
      expect(panned.bottom, closeTo(1.0, 1e-9));
    });

    test(
      'cropBoxToNormalizedSource clips to the image, never out of range',
      () {
        final Rect? result = CropGeometry.cropBoxToNormalizedSource(
          cropBox: const Rect.fromLTWH(-200, -100, 2000, 1600),
          displayRect: const Rect.fromLTWH(100, 50, 600, 500),
          transform: Matrix4.identity(),
        );
        expect(result, isNotNull);
        expect(result!.left, 0.0);
        expect(result.top, 0.0);
        expect(result.right, 1.0);
        expect(result.bottom, 1.0);
      },
    );

    test('normalizedToContainerRect maps into the letterboxed image area', () {
      // A 2:3 image inside a 1:2 container is limited by width: the image
      // becomes 300x450 and is letterboxed top/bottom by 75px on each side.
      final full = CropGeometry.normalizedToContainerRect(
        normalized: const Rect.fromLTWH(0, 0, 1, 1),
        rotatedImageSize: const Size(800, 1200),
        container: const Size(300, 600),
      );
      expect(full.left, closeTo(0, 1e-9));
      expect(full.width, closeTo(300, 1e-9));
      expect(full.height, closeTo(450, 1e-9));
      expect(full.top, closeTo(75, 1e-9));

      // Half of the image width, still inside the letterboxed band.
      final half = CropGeometry.normalizedToContainerRect(
        normalized: const Rect.fromLTRB(0.25, 0, 0.75, 1),
        rotatedImageSize: const Size(800, 1200),
        container: const Size(300, 600),
      );
      expect(half.left, closeTo(75, 1e-9));
      expect(half.width, closeTo(150, 1e-9));
      expect(half.top, closeTo(75, 1e-9));
      expect(half.height, closeTo(450, 1e-9));
    });
  });
}
