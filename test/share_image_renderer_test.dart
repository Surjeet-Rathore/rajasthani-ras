import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a 512px circular PNG preserves transparent corners', () async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawCircle(
      const ui.Offset(256, 256),
      256,
      ui.Paint()..color = const ui.Color(0xffe65100),
    );
    final image = await recorder.endRecording().toImage(512, 512);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();

    expect(byteData, isNotNull);
    final pngBytes = byteData!.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    final pngHeader = ByteData.sublistView(pngBytes);
    expect(pngHeader.getUint32(16), 512);
    expect(pngHeader.getUint32(20), 512);

    final codec = await ui.instantiateImageCodec(pngBytes);
    try {
      final decodedImage = (await codec.getNextFrame()).image;
      try {
        final pixels = await decodedImage.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        expect(pixels, isNotNull);
        expect(pixels!.getUint8(3), 0);
        expect(pixels.getUint8((256 * 512 + 256) * 4 + 3), 255);
      } finally {
        decodedImage.dispose();
      }
    } finally {
      codec.dispose();
    }
  });
}
