import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';

Future<void> exportPosterToGalleryImpl({
  required BuildContext context,
  required ScreenshotController controller,
}) async {
  throw UnsupportedError(
    'Saving to the gallery is only supported on Android and iOS.',
  );
}
