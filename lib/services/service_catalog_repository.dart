import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/garage_service.dart';

/// Sumber data katalog layanan dari folder asset.
///
/// Data dipisahkan dari kode tampilan: halaman hanya memanggil [load] dan
/// tidak tahu apakah datanya berasal dari asset, server, atau basis data.
class ServiceCatalogRepository {
  ServiceCatalogRepository({AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/data/services.json';

  final AssetBundle _bundle;

  /// Membaca file JSON sebagai teks lalu mengurainya menjadi model Dart.
  /// Melempar [FormatException] bila isi file bukan JSON yang valid.
  Future<List<GarageService>> load() async {
    final text = await _bundle.loadString(assetPath);
    final decoded = json.decode(text);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Katalog harus berupa objek JSON');
    }
    return GarageServiceSeries.fromJson(decoded).data;
  }
}
