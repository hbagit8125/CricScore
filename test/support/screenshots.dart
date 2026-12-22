import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the bundled fonts so text and icons are drawn as on a phone.
Future<void> loadAppFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json'));
  for (final family in (manifest as List).cast<Map<String, Object?>>()) {
    final loader = FontLoader(family['family']! as String);
    for (final font
        in (family['fonts']! as List).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
  }
}

/// Saves what is on screen to build/screenshots/[name].png.
Future<void> screenshot(WidgetTester tester, String name) async {
  // Tests draw shadows as hard shapes unless told otherwise.
  debugDisableShadows = false;
  for (final box in tester.allRenderObjects) {
    box.markNeedsPaint();
  }
  await tester.pump();
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final ratio = tester.view.devicePixelRatio;
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    debugPrint('shot $name ${image.width}x${image.height} @$ratio');
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/screenshots/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
  debugDisableShadows = true;
}
