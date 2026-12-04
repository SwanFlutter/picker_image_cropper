import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:picker_image_cropper/picker_image_cropper.dart';

class NewScreen extends StatefulWidget {
  const NewScreen({super.key});

  @override
  State<NewScreen> createState() => _NewScreenState();
}

class _NewScreenState extends State<NewScreen> {
  String? _selectedFilePath;
  Uint8List? _selectedBytes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('تست Callback جدید')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: () {
                ImagePickerCropper.pickAndCropWithCallback(
                  context: context,
                  labels: CropperLabels.persian,
                  onCompleted: (filePath, bytes) {
                    setState(() {
                      _selectedFilePath = filePath;
                      _selectedBytes = bytes;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تصویر با موفقیت انتخاب شد!\nFile: ${filePath != null ? 'موجود' : 'خالی'}\nBytes: ${bytes != null ? '${bytes.length} بایت' : 'خالی'}',
                        ),
                      ),
                    );
                  },
                  onFileCompleted: (filePath) {
                    debugPrint('فایل دریافت شد: $filePath');
                  },
                  onBytesCompleted: (bytes) {
                    debugPrint('بایت‌ها دریافت شد: ${bytes.length} بایت');
                  },
                );
              },
              child: Text('انتخاب تصویر با Callback جدید'),
            ),
            const SizedBox(height: 20),
            if (_selectedFilePath != null) ...[
              Text('فایل: $_selectedFilePath'),
              const SizedBox(height: 10),
            ],
            if (_selectedBytes != null) ...[
              Text('حجم بایت‌ها: ${_selectedBytes!.length} بایت'),
              const SizedBox(height: 10),
              Container(
                height: 200,
                width: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                ),
                child: Image.memory(_selectedBytes!, fit: BoxFit.cover),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
