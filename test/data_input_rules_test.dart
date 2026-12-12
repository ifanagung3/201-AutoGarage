import 'package:auto_garage_201/core/utils/data_parse.dart';
import 'package:auto_garage_201/core/utils/input_rules.dart';
import 'package:auto_garage_201/models/booking_model.dart';
import 'package:auto_garage_201/models/vehicle_model.dart';
import 'package:auto_garage_201/screens/notifikasi/notifikasi_screen.dart';
import 'package:auto_garage_201/services/booking_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _booking([Map<String, dynamic> override = const {}]) => {
      'userId': 'u1',
      'vehicleName': 'Toyota Avanza',
      'vehicleYear': 2020,
      'vehicleKm': 35000,
      'serviceName': 'Servis Berkala',
      'bookingDate': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'estimatedCost': 350000,
      'status': BookingStatus.waiting,
      'currentStep': 1,
      'totalSteps': 5,
      'createdAt': Timestamp.fromDate(DateTime(2026, 11, 30)),
      ...override,
    };

void main() {
  group('membaca booking dari Firestore', () {
    test('angka sebagai teks atau desimal tetap terbaca', () {
      final b = BookingModel.fromFirestore(
        _booking({
          'vehicleYear': '2020',
          'vehicleKm': 35000.0,
          'currentStep': 2.0,
          'estimatedCost': '350000',
        }),
        'b1',
      );
      expect(b.vehicleYear, 2020);
      expect(b.vehicleKm, 35000);
      expect(b.currentStep, 2);
      expect(b.estimatedCost, 350000);
    });

    test('tanggal sebagai teks, DateTime, atau epoch tetap terbaca', () {
      for (final date in [
        '2026-12-01',
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 1).millisecondsSinceEpoch,
      ]) {
        final b =
            BookingModel.fromFirestore(_booking({'bookingDate': date}), 'b');
        expect(b.bookingDate, DateTime(2026, 12, 1), reason: '$date');
      }
    });

    test('nilai di luar batas dirapikan', () {
      final b = BookingModel.fromFirestore(
        _booking({'currentStep': -1, 'estimatedCost': -50000, 'status': 3}),
        'b',
      );
      expect(b.currentStep, 0);
      expect(b.estimatedCost, 0);
      expect(b.status, '3');
    });

    test('1 dokumen rusak tidak menggagalkan 5.000 lainnya', () {
      final docs = [
        for (var i = 0; i < 5000; i++) (id: 'b$i', data: _booking()),
      ];
      docs[2500] = (id: 'rusak', data: {'bookingDate': Object()});
      final list = parseBookings(docs);
      expect(list.length, 5000);
    });
  });

  test('kendaraan dengan kolom hilang tidak tampil sebagai data palsu', () {
    final v = VehicleModel.fromMap({'year': '2019', 'kilometer': 1500.0}, 'v');
    expect(v.year, 2019);
    expect(v.kilometer, 1500);
    expect(v.fullName, 'Kendaraan (2019)');
    expect(v.platNumber, '-');
    expect(VehicleModel.fromMap({}, 'v').fullName, 'Kendaraan');
  });

  group('nominal Rupiah', () {
    test('format yang biasa diketik orang Indonesia', () {
      expect(parseRupiah('350000'), 350000);
      expect(parseRupiah('350.000'), 350000);
      expect(parseRupiah('Rp 350.000'), 350000);
      expect(parseRupiah('rp350.000,50'), 350000.5);
      expect(parseRupiah(' 1.250.000 '), 1250000);
    });

    test('menolak nilai berbahaya atau salah ketik', () {
      for (final input in [
        '',
        'NaN',
        'Infinity',
        '-50000',
        '0',
        '1e12',
        '350,000',
        '35.00',
        'abc',
        '100.000.001',
      ]) {
        expect(parseRupiah(input), isNull, reason: input);
        expect(validateRupiah(input), isNotNull, reason: input);
      }
    });
  });

  test('diskon promo hanya 1 sampai 100', () {
    expect(parseDiscount('10'), 10);
    expect(parseDiscount('25%'), 25);
    for (final input in ['', 'abc', '0', '500', '-20', '10.5']) {
      expect(parseDiscount(input), isNull, reason: input);
    }
  });

  test('tanggal rusak atau mustahil dibaca sebagai null, bukan crash', () {
    expect(asDateOrNull(8640000000000001), isNull);
    expect(asDateOrNull(-8640000000000001), isNull);
    // Bilangan int terkecil: abs()-nya meluap dan tetap negatif.
    expect(asDateOrNull(-9223372036854775807 - 1), isNull);
    expect(asDateOrNull(9223372036854775807), isNull);
    expect(asDateOrNull('2026-02-30'), isNull);
    expect(asDateOrNull('9999-99-99'), isNull);
    expect(asDateOrNull('2026-02-28'), DateTime(2026, 2, 28));
  });

  test('totalSteps rusak kembali ke 5', () {
    final b = BookingModel.fromFirestore(
      _booking({'totalSteps': 0, 'currentStep': 3}),
      'b',
    );
    expect(b.totalSteps, 5);
    expect(b.currentStep, 3);
  });

  test('tahun dan kilometer kendaraan', () {
    final now = DateTime(2026, 12, 4);
    expect(validateVehicleYear('2020', now: now), isNull);
    expect(validateVehicleYear('2027', now: now), isNull);
    for (final input in ['', '0', '1979', '2028', 'abc']) {
      expect(validateVehicleYear(input, now: now), isNotNull, reason: input);
    }
    expect(parseKm(''), 0);
    expect(parseKm('35.000'), 35000);
    expect(parseKm('2000000'), 2000000);
    for (final input in [
      '-1',
      '2000001',
      '1e9',
      'abc',
      '.',
      '1.2.3',
      '35,000'
    ]) {
      expect(parseKm(input), isNull, reason: input);
    }
  });

  test('notifikasi dengan jenis data salah tetap terbaca', () {
    final item = NotificationItem.fromFirestore({
      'title': 123,
      'message': null,
      'createdAt': 'bukan tanggal',
      'category': ['Promo'],
      'isRead': 'true',
    }, 'n1');
    expect(item.title, '123');
    expect(item.message, '');
    expect(item.category, '[Promo]');
    expect(item.isRead, isFalse);
  });
}
