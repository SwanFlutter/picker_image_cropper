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
}
