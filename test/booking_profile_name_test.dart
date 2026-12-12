// ignore_for_file: subtype_of_sealed_class

import 'package:auto_garage_201/services/booking_service.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _User extends Fake implements User {
  @override
  String get uid => 'customer-1';

  // Berbeda dengan nama di profil, seperti nama akun Google.
  @override
  String? get displayName => 'Nama Google';

  @override
  String? get phoneNumber => null;
}

class _Auth extends Fake implements FirebaseAuth {
  @override
  User? get currentUser => _User();
}

void main() {
  test('booking pelanggan memakai nama profil, bukan displayName akun',
      () async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('customer-1').set({
      'name': 'Budi Santoso',
      'phone': '0812',
      'role': 'customer',
    });
    final service = BookingService.withDependencies(firestore: db, auth: _Auth());

    final id = await service.createBooking(
      vehicleName: 'Toyota Avanza',
      vehiclePlat: 'B 1234 ABC',
      vehicleYear: 2020,
      vehicleKm: 50000,
      serviceName: 'Servis Berkala',
      bookingDate: bookingDay(DateTime.now()).add(const Duration(days: 3)),
      bookingTime: '09:00 WIB',
      estimatedCost: 350000,
    );

    final saved = (await db.collection('bookings').doc(id).get()).data()!;
    expect(saved['userName'], 'Budi Santoso');
  });
}
