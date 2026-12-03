import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rajasthani_ras/features/themes/presentation/services/whatsapp_share_service.dart';

const _channel = MethodChannel('com.beone.rajasthani_ras/whatsapp_share');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const service = WhatsAppShareService();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
  });

  test('sends the image only through the dedicated WhatsApp method', () async {
    MethodCall? receivedCall;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      receivedCall = call;
      return null;
    });

    await service.shareImage('/cache/share.png');

    expect(receivedCall?.method, 'shareImage');
    expect(receivedCall?.arguments, {'path': '/cache/share.png'});
  });

  test('preserves the explicit WhatsApp-not-installed error', () async {
    messenger.setMockMethodCallHandler(_channel, (call) async {
      throw PlatformException(
        code: 'whatsapp_not_installed',
        message: 'WhatsApp is not installed.',
      );
    });

    await expectLater(
      service.shareImage('/cache/share.png'),
      throwsA(
        isA<PlatformException>().having(
          (error) => error.code,
          'code',
          'whatsapp_not_installed',
        ),
      ),
    );
  });

  test(
    'preserves WhatsApp launch failures without trying another app',
    () async {
      MethodCall? receivedCall;
      messenger.setMockMethodCallHandler(_channel, (call) async {
        receivedCall = call;
        throw PlatformException(
          code: 'share_failed',
          message: 'Launch failed.',
        );
      });

      await expectLater(
        service.shareImage('/cache/share.png'),
        throwsA(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'share_failed',
          ),
        ),
      );
      expect(receivedCall?.method, 'shareImage');
    },
  );
}
