import 'package:flutter/material.dart';

import '../core/utils/data_parse.dart';

class GarageService {
  const GarageService({
    this.id = '',
    required this.name,
    required this.description,
    required this.priceLabel,
    required this.basePrice,
    this.maxPrice,
    required this.group,
    required this.icon,
    this.priceNote,
    this.estimationCategory,
    this.options = const [],
  });

  /// Membaca satu item dari assets/data/services.json. Field yang hilang
  /// atau bertipe salah diganti nilai bawaan, supaya satu item rusak tidak
  /// menghentikan seluruh katalog.
  factory GarageService.fromJson(Map<String, dynamic> json) {
    final options = json['options'];
    return GarageService(
      id: asString(json['id']),
      name: asString(json['name']),
      description: asString(json['description']),
      priceLabel: asString(json['priceLabel']),
      basePrice: asInt(json['basePrice']),
      maxPrice: json['maxPrice'] == null ? null : asInt(json['maxPrice']),
      group: asString(json['group'], fallback: 'Lainnya'),
      icon: iconFor(asStringOrNull(json['icon'])),
      priceNote: asStringOrNull(json['priceNote']),
      estimationCategory: asStringOrNull(json['estimationCategory']),
      options:
          options is List ? options.whereType<String>().toList() : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'priceLabel': priceLabel,
        'basePrice': basePrice,
        'maxPrice': maxPrice,
        'group': group,
        'icon': iconKeyOf(icon),
        'priceNote': priceNote,
        'estimationCategory': estimationCategory,
        'options': options,
      };

  /// Nama ikon di JSON. IconData tidak bisa disimpan sebagai teks, jadi
  /// JSON menyimpan kuncinya dan model memetakannya ke ikon Material.
  static const icons = <String, IconData>{
    'build_circle': Icons.build_circle_outlined,
    'oil_barrel': Icons.oil_barrel_outlined,
    'settings': Icons.settings_outlined,
    'car_repair': Icons.car_repair_outlined,
    'ac_unit': Icons.ac_unit_outlined,
    'tune': Icons.tune_outlined,
    'tire_repair': Icons.tire_repair_outlined,
    'memory': Icons.memory_outlined,
    'science': Icons.science_outlined,
    'air': Icons.air_outlined,
  };

  static IconData iconFor(String? key) =>
      icons[key] ?? Icons.miscellaneous_services_outlined;

  static String? iconKeyOf(IconData icon) {
    for (final entry in icons.entries) {
      if (entry.value == icon) return entry.key;
    }
    return null;
  }

  final String id;
  final String name;
  final String description;
  final String priceLabel;
  final int basePrice;

  /// Batas atas harga katalog; null kalau harganya tetap.
  final int? maxPrice;
  final String group;
  final IconData icon;
  final String? priceNote;
  final String? estimationCategory;
  final List<String> options;
}

/// Pembungkus daftar layanan: membaca kunci "data" pada JSON berlapis
/// lalu memetakan setiap elemen dengan [GarageService.fromJson].
class GarageServiceSeries {
  const GarageServiceSeries({required this.data});

  factory GarageServiceSeries.fromJson(Map<String, dynamic> json) {
    final list = json['data'];
    return GarageServiceSeries(
      data: list is List
          ? list
              .whereType<Map<String, dynamic>>()
              .map(GarageService.fromJson)
              .toList()
          : const [],
    );
  }

  final List<GarageService> data;

  Map<String, dynamic> toJson() =>
      {'data': data.map((service) => service.toJson()).toList()};
}

class GarageServiceCatalog {
  static const services = <GarageService>[
    GarageService(
      id: 'servis-berkala',
      name: 'Servis Berkala',
      description:
          'Tune-up, pembersihan throttle body, pemeriksaan 40 titik dan sistem rem.',
      priceLabel: 'Rp 350.000',
      basePrice: 350000,
      group: 'Servis Rutin',
      icon: Icons.build_circle_outlined,
      estimationCategory: 'Servis Rutin',
    ),
    GarageService(
      id: 'ganti-oli',
      name: 'Ganti Oli Mesin & Transmisi',
      description:
          'Pilihan oli sesuai spesifikasi kendaraan dan penggantian filter oli.',
      priceLabel: 'Rp 150.000 (jasa)',
      basePrice: 150000,
      group: 'Servis Rutin',
      icon: Icons.oil_barrel_outlined,
      priceNote: 'Harga jasa; oli dan filter mengikuti pilihan kendaraan.',
      estimationCategory: 'Servis Rutin',
    ),
    GarageService(
      id: 'overhaul-mesin',
      name: 'Overhaul Mesin (Turun Mesin)',
      description:
          'Pemeriksaan ruang bakar, skir klep, packing, piston dan komponen mesin.',
      priceLabel: 'Rp 2.500.000',
      basePrice: 2500000,
      group: 'Servis Rutin',
      icon: Icons.settings_outlined,
      priceNote:
          'Harga awal; kebutuhan suku cadang ditentukan setelah pemeriksaan.',
      estimationCategory: 'Overhaul Mesin',
    ),
    GarageService(
      id: 'rem-understeel',
      name: 'Perawatan Sistem Rem & Understeel',
      description: 'Pemeriksaan rem, kampas, bushing arm dan shock absorber.',
      priceLabel: 'Rp 200.000',
      basePrice: 200000,
      group: 'Servis Rutin',
      icon: Icons.car_repair_outlined,
      priceNote: 'Harga awal; suku cadang dapat dikenakan biaya terpisah.',
      estimationCategory: 'Kaki-kaki',
    ),
    GarageService(
      id: 'ac-service',
      name: 'AC Service',
      description: 'Pembersihan dan pengisian freon AC.',
      priceLabel: 'Rp 200.000',
      basePrice: 200000,
      group: 'Servis Rutin',
      icon: Icons.ac_unit_outlined,
      estimationCategory: 'AC Service',
    ),
    GarageService(
      id: 'tune-up',
      name: 'Tune Up',
      description: 'Pembersihan mesin dan penyetelan performa.',
      priceLabel: 'Rp 300.000',
      basePrice: 300000,
      group: 'Servis Rutin',
      icon: Icons.tune_outlined,
      estimationCategory: 'Tune Up',
    ),
    GarageService(
      id: 'ganti-ban',
      name: 'Ganti Ban',
      description: 'Penggantian dan balancing ban mobil.',
      priceLabel: 'Rp 400.000',
      basePrice: 400000,
      group: 'Servis Rutin',
      icon: Icons.tire_repair_outlined,
      estimationCategory: 'Ganti Ban',
    ),
    GarageService(
      id: 'tuning-ecu',
      name: 'Tuning ECU & Remap Stage 1 / 2',
      description: 'Optimasi kurva torsi dan tenaga; dyno baseline termasuk.',
      priceLabel: 'Rp 800.000–2.500.000',
      basePrice: 800000,
      maxPrice: 2500000,
      group: 'Performa & Diesel',
      icon: Icons.memory_outlined,
      priceNote: 'Harga akhir mengikuti kendaraan dan pilihan stage.',
      options: ['Stage 1', 'Stage 2'],
    ),
    GarageService(
      id: 'purging-diesel',
      name: 'Purging Diesel & Kalibrasi Injektor',
      description: 'Pembersihan deposit solar common rail tanpa bongkar mesin.',
      priceLabel: 'Rp 450.000',
      basePrice: 450000,
      group: 'Performa & Diesel',
      icon: Icons.science_outlined,
    ),
    GarageService(
      id: 'downpipe-stainless',
      name: 'Pemasangan Downpipe Stainless 304',
      description:
          'Pilihan PnP untuk Innova, Fortuner dan Pajero; konfirmasi kecocokan kendaraan.',
      priceLabel: 'Rp 1.450.000',
      basePrice: 1450000,
      group: 'Performa & Diesel',
      icon: Icons.air_outlined,
    ),
  ];

  /// Layanan untuk kalkulator estimasi: nama layanan, atau layanan pertama
  /// dari satu kategori.
  static GarageService? forEstimation(String nameOrCategory) {
    final named = findByName(nameOrCategory);
    if (named != null) return named;
    for (final service in services) {
      if (service.estimationCategory == nameOrCategory) return service;
    }
    return null;
  }

  static GarageService? findByName(String? name) {
    for (final service in services) {
      if (service.name == name) return service;
    }
    return null;
  }
}
