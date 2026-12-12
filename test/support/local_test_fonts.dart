import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
// Test fixture only: avoid network font fetching.
// ignore: implementation_imports
import 'package:google_fonts/src/google_fonts_base.dart' as font_test;

class _Fonts extends AssetManifest {
  @override
  List<String> listAssets() => [
        for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold'])
          'test-fonts/Poppins-$weight.ttf',
      ];
  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

void configureLocalTestFonts(TestWidgetsFlutterBinding binding) {
  GoogleFonts.config.allowRuntimeFetching = false;
  font_test.assetManifest = _Fonts();
  binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets',
      (message) async {
    final key = const StringCodec().decodeMessage(message)!;
    final path = key.startsWith('test-fonts/')
        ? '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf'
        : 'build/unit_test_assets/$key';
    final file = File(path);
    return file.existsSync()
        ? ByteData.sublistView(file.readAsBytesSync())
        : null;
  });
}
