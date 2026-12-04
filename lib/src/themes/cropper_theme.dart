import 'package:material_ui/material_ui.dart';

/// Theme configuration for the image cropper
class CropperTheme {
  final Color backgroundColor;
  final Color appBarColor;
  final Color appBarForegroundColor;
  final Color toolbarColor;
  final Color toolbarBorderColor;
  final Color dropdownColor;
  final Color dropdownTextColor;
  final Color dropdownIconColor;
  final Color controlButtonColor;
  final Color controlButtonBorderColor;
  final Color controlButtonActiveColor;
  final Color controlButtonTextColor;
  final Color cropBorderColor;
  final Color handleColor;
  final Color gridColor;
  final Color overlayColor;

  const CropperTheme({
    this.backgroundColor = const Color(0xFF1A1A1A),
    this.appBarColor = const Color(0xFF2A2A2A),
    this.appBarForegroundColor = Colors.white,
    this.toolbarColor = const Color(0xFF2A2A2A),
    this.toolbarBorderColor = const Color(0xFF3A3A3A),
    this.dropdownColor = const Color(0xFF2A2A2A),
    this.dropdownTextColor = Colors.white,
    this.dropdownIconColor = Colors.white70,
    this.controlButtonColor = const Color(0xFF404040),
    this.controlButtonBorderColor = const Color(0xFF505050),
    this.controlButtonActiveColor = Colors.blue,
    this.controlButtonTextColor = Colors.white70,
    this.cropBorderColor = Colors.white,
    this.handleColor = Colors.blue,
    this.gridColor = Colors.white54,
    this.overlayColor = const Color(0x99000000),
  });

  /// Dark theme (default)
  static const CropperTheme dark = CropperTheme();

  /// Light theme
  static const CropperTheme light = CropperTheme(
    backgroundColor: Colors.white,
    appBarColor: Colors.white,
    appBarForegroundColor: Colors.black,
    toolbarColor: Colors.white,
    toolbarBorderColor: Color(0xFFE0E0E0),
    dropdownColor: Colors.white,
    dropdownTextColor: Colors.black,
    dropdownIconColor: Colors.black54,
    controlButtonColor: Color(0xFFF5F5F5),
    controlButtonBorderColor: Color(0xFFE0E0E0),
    controlButtonActiveColor: Colors.blue,
    controlButtonTextColor: Colors.black54,
    cropBorderColor: Colors.black,
    handleColor: Colors.blue,
    gridColor: Colors.black54,
    overlayColor: Color(0x99FFFFFF),
  );

  /// Blue theme
  static const CropperTheme blue = CropperTheme(
    backgroundColor: Color(0xFF0D1B2A),
    appBarColor: Color(0xFF1B263B),
    appBarForegroundColor: Colors.white,
    toolbarColor: Color(0xFF1B263B),
    toolbarBorderColor: Color(0xFF415A77),
    dropdownColor: Color(0xFF1B263B),
    dropdownTextColor: Colors.white,
    dropdownIconColor: Colors.white70,
    controlButtonColor: Color(0xFF415A77),
    controlButtonBorderColor: Color(0xFF778DA9),
    controlButtonActiveColor: Color(0xFF0077B6),
    controlButtonTextColor: Colors.white70,
    cropBorderColor: Color(0xFF0077B6),
    handleColor: Color(0xFF0077B6),
    gridColor: Color(0xFF778DA9),
    overlayColor: Color(0x990D1B2A),
  );
}
