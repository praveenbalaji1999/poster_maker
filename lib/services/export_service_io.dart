import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';

Future<void> exportPosterToGalleryImpl({
  required BuildContext context,
  required ScreenshotController controller,
}) async {
  if (!Platform.isAndroid && !Platform.isIOS) {
    throw UnsupportedError(
      'Saving to the gallery is only supported on Android and iOS.',
    );
  }

  final dpr = MediaQuery.devicePixelRatioOf(context);
  final pixelRatio = math.max(3.0, dpr * 2.0);

  final bytes = await controller.capture(
    pixelRatio: pixelRatio,
    delay: const Duration(milliseconds: 80),
  );
  if (bytes == null || bytes.isEmpty) {
    throw StateError('Could not capture the poster (empty image).');
  }

  final tempDir = await getTemporaryDirectory();
  final baseName = 'poster_${DateTime.now().millisecondsSinceEpoch}';
  final file = File('${tempDir.path}/$baseName.png');
  await file.writeAsBytes(bytes, flush: true);

  final dynamic result = await ImageGallerySaverPlus.saveFile(
    file.path,
    name: baseName,
    isReturnPathOfIOS: false,
  );

  if (!_gallerySaveSucceeded(result)) {
    final err = result is Map ? result['errorMessage'] : result;
    throw StateError('Could not save to gallery${err != null ? ': $err' : ''}.');
  }
}

bool _gallerySaveSucceeded(dynamic result) {
  if (result is Map) {
    return result['isSuccess'] == true;
  }
  return false;
}
