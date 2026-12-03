import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

Future<Uint8List> renderSharePng(RenderRepaintBoundary boundary) async {
  final image = await boundary.toImage(pixelRatio: 512 / boundary.size.width);
  try {
    if (image.width != 512 || image.height != 512) {
      throw StateError('The share image must be exactly 512 × 512 pixels.');
    }

    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw StateError('The share image could not be generated.');
    }
    return byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
  } finally {
    image.dispose();
  }
}
