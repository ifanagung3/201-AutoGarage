import 'dart:convert';
import 'dart:io';

import 'package:auto_garage_201/models/garage_service.dart';
import 'package:auto_garage_201/services/service_catalog_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// AssetBundle palsu: mengembalikan teks yang sudah ditentukan, supaya
/// repository diuji tanpa membaca file sungguhan.
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.text);
  final String text;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
}

Map<String, dynamic> _assetJson() =>
    json.decode(File('assets/data/services.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  group('GarageService.fromJson / toJson', () {
    late Map<String, dynamic> ecuJson;

    setUp(() {
      // Arrange bersama: satu item lengkap dengan opsi dan catatan harga.
      ecuJson = {
        'id': 'tuning-ecu',
        'name': 'Tuning ECU & Remap Stage 1 / 2',
        'description': 'Optimasi kurva torsi dan tenaga.',
        'priceLabel': 'Rp 800.000–2.500.000',
        'basePrice': 800000,
        'group': 'Performa & Diesel',
        'icon': 'memory',
        'priceNote': 'Harga akhir mengikuti kendaraan.',
        'estimationCategory': null,
        'options': ['Stage 1', 'Stage 2'],
      };
    });

    test('fromJson membaca setiap field menjadi properti bertipe', () {
      // Act
      final service = GarageService.fromJson(ecuJson);

      // Assert
      expect(service.id, 'tuning-ecu');
      expect(service.basePrice, 800000);
      expect(service.icon, Icons.memory_outlined);
      expect(service.options, ['Stage 1', 'Stage 2']);
      expect(service.estimationCategory, isNull);
    });

    test('field kosong atau salah tipe diganti nilai bawaan, tidak crash', () {
      // Arrange
      final broken = {'name': 'Cuci Mobil', 'basePrice': 'gratis', 'icon': 9};

      // Act
      final service = GarageService.fromJson(broken);

      // Assert
      expect(service.name, 'Cuci Mobil');
      expect(service.basePrice, 0);
      expect(service.group, 'Lainnya');
      expect(service.icon, Icons.miscellaneous_services_outlined);
      expect(service.options, isEmpty);
    });

    test('toJson lalu fromJson menghasilkan data yang sama', () {
      // Arrange
      final original = GarageService.fromJson(ecuJson);

      // Act
      final roundTrip = GarageService.fromJson(original.toJson());

      // Assert
      expect(roundTrip.toJson(), original.toJson());
      expect(original.toJson()['icon'], 'memory');
    });
  });

  group('assets/data/services.json', () {
    test('berisi minimal delapan item dengan atribut seragam', () {
      final items = _assetJson()['data'] as List;

      expect(items.length, greaterThanOrEqualTo(8));
      for (final item in items.cast<Map<String, dynamic>>()) {
        expect(item.keys,
            containsAll(['id', 'name', 'priceLabel', 'basePrice', 'icon']));
        expect(GarageService.icons.containsKey(item['icon']), isTrue,
            reason: '${item['name']} memakai ikon yang tidak dikenal');
      }
    });

    test('isi JSON sama dengan katalog di kode (harga dicek rules server)', () {
      final fromAsset = GarageServiceSeries.fromJson(_assetJson()).data;

      expect(
        fromAsset.map((s) => s.toJson()).toList(),
        GarageServiceCatalog.services.map((s) => s.toJson()).toList(),
      );
    });
  });

  group('ServiceCatalogRepository', () {
    test('memuat dan mengurai katalog dari asset bundle', () async {
      final repository = ServiceCatalogRepository(
        bundle:
            _FakeBundle(File('assets/data/services.json').readAsStringSync()),
      );

      final services = await repository.load();

      expect(services, hasLength(GarageServiceCatalog.services.length));
      expect(services.first.name, 'Servis Berkala');
    });

    test('isi asset yang bukan JSON valid melempar FormatException', () {
      final repository =
          ServiceCatalogRepository(bundle: _FakeBundle('{rusak'));

      expect(repository.load(), throwsA(isA<FormatException>()));
    });
  });
}
