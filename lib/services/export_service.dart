import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';

import 'export_service_stub.dart'
    if (dart.library.io) 'export_service_io.dart' as export_impl;

/// Captures the poster canvas as a **high-resolution PNG** and saves it to the
/// device **photo gallery** using [ImageGallerySaver].
///
/// Implementation uses the [screenshot] package’s [ScreenshotController] around
/// the canvas, [path_provider] to stage a temp `.png` file, then
/// `ImageGallerySaver.saveFile` so the original **PNG** is preserved (unlike
/// `saveImage`, which encodes JPEG on Android).
class PosterExportService {
  PosterExportService._();

  /// Device pixel ratio is used to scale output: at least **3×**, or **2× DPR**
  /// when that is larger—so exports are sharper than the on-screen preview.
  static Future<void> exportPosterToGallery({
    required BuildContext context,
    required ScreenshotController controller,
  }) {
    return export_impl.exportPosterToGalleryImpl(
      context: context,
      controller: controller,
    );
  }

  /// `true` for Android / iOS builds (gallery APIs). Always `false` on web.
  static bool get supportsGalleryExport {
    if (kIsWeb) return false;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return true;
      default:
        return false;
    }
  }
}
