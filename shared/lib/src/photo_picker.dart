import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// يخلي المستخدم يلتقط صورة أو يختارها من المعرض، ويرجعها مصغّرة (256px) كنص base64
/// حتى تنحفظ مباشرة بقاعدة البيانات بدون Firebase Storage.
Future<String?> pickPhotoBase64(BuildContext context) async {
  final src = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.photo_camera_outlined),
          title: const Text('التقاط صورة'),
          onTap: () => Navigator.pop(c, ImageSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined),
          title: const Text('اختيار من المعرض'),
          onTap: () => Navigator.pop(c, ImageSource.gallery),
        ),
      ]),
    ),
  );
  if (src == null) return null;
  try {
    final x = await ImagePicker().pickImage(
      source: src,
      maxWidth: 256,
      maxHeight: 256,
      imageQuality: 65,
      preferredCameraDevice: CameraDevice.front,
    );
    if (x == null) return null;
    return base64Encode(await x.readAsBytes());
  } catch (_) {
    return null;
  }
}
