import '../core/utils/data_parse.dart';

class VehicleModel {
  final String id;
  final String userId;
  final String brand;
  final String model;
  final String platNumber;
  final int year;
  final int kilometer;

  VehicleModel({
    required this.id,
    required this.userId,
    required this.brand,
    required this.model,
    required this.platNumber,
    required this.year,
    required this.kilometer,
  });

  String get fullName {
    final name = '$brand $model'.trim();
    final label = name.isEmpty ? 'Kendaraan' : name;
    return year > 0 ? '$label ($year)' : label;
  }

  /// Kolom yang hilang dibiarkan kosong, bukan diisi contoh seperti
  /// "Toyota Avanza", supaya data rusak tidak tampil sebagai data asli.
  factory VehicleModel.fromMap(Map<String, dynamic> data, String id) {
    return VehicleModel(
      id: id,
      userId: asString(data['userId']),
      brand: asString(data['brand']),
      model: asString(data['model']),
      platNumber: asString(data['platNumber'], fallback: '-'),
      year: asInt(data['year']).clamp(0, 2100),
      kilometer: asInt(data['kilometer']).clamp(0, 9999999),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'brand': brand,
      'model': model,
      'platNumber': platNumber,
      'year': year,
      'kilometer': kilometer,
    };
  }
}
