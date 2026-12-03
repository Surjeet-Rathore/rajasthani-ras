import 'package:flutter/services.dart';

class WhatsAppShareService {
  const WhatsAppShareService();

  static const _channel = MethodChannel(
    'com.beone.rajasthani_ras/whatsapp_share',
  );

  Future<void> shareImage(String imagePath) {
    return _channel.invokeMethod<void>('shareImage', {'path': imagePath});
  }
}
