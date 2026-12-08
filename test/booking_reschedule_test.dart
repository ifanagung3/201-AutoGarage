// ignore_for_file: subtype_of_sealed_class
import 'package:auto_garage_201/models/booking_model.dart';
import 'package:auto_garage_201/screens/admin/admin_booking_screen.dart';
import 'package:auto_garage_201/services/booking_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _AdminAuth extends Fake implements FirebaseAuth {
  @override
  User? get currentUser => null;
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final oldDay = DateTime(2027, 1, 11);
  final newDay = DateTime(2027, 1, 12);
  final oldSlot = slotIdFor(oldDay, '09:00');
  final newSlot = slotIdFor(newDay, '10:00');

  late FakeFirebaseFirestore db;
  late BookingService service;

  Future<void> seedBooking(String id,
      {String status = BookingStatus.waiting, bool withSlot = true}) async {
    await db.collection('bookings').doc(id).set({
      'userId': 'customer-1',
      'serviceName': 'Servis Berkala',
      'vehiclePlat': 'B 1234 AG',
      'bookingDate': Timestamp.fromDate(storedBookingDate(oldDay)),
      'bookingTime': '09:00 WIB',
      'status': status,
      if (withSlot) 'slotId': oldSlot,
    });
    if (withSlot) {
      await db.collection('bookingSlots').doc(oldSlot).set({
        'bookingIds': [id]
      });
    }
  }

  Future<List<String>> seats(String slotId) async => slotBookingIds(
      (await db.collection('bookingSlots').doc(slotId).get()).data());

  setUp(() {
    db = FakeFirebaseFirestore();
    service =
        BookingService.withDependencies(firestore: db, auth: _AdminAuth());
  });

  test('memindahkan kursi dari slot lama ke slot baru bersama jadwalnya',
      () async {
    await seedBooking('b1');

    expect(await service.rescheduleBooking('b1', date: newDay, time: '10:00'),
        isTrue);

    final data = (await db.collection('bookings').doc('b1').get()).data()!;
    expect(data['slotId'], newSlot);
    expect(data['bookingTime'], '10:00 WIB');
    expect(
        (data['bookingDate'] as Timestamp)
            .toDate()
            .isAtSameMomentAs(storedBookingDate(newDay)),
        isTrue);
    expect(await seats(oldSlot), isEmpty);
    expect(await seats(newSlot), ['b1']);

    final notes = await db.collection('notifications').get();
    expect(notes.docs, hasLength(1));
    expect(notes.docs.single.data()['userId'], 'customer-1');
    expect(notes.docs.single.data()['title'], 'Jadwal servis diubah');
    expect(notes.docs.single.data()['message'], contains('10:00 WIB'));
  });

  test('menolak jam yang sudah penuh tanpa mengubah apa pun', () async {
    await seedBooking('b1');
    await db.collection('bookingSlots').doc(newSlot).set({
      'bookingIds': ['x1', 'x2']
    });

    await expectLater(
        service.rescheduleBooking('b1', date: newDay, time: '10:00'),
        throwsA(isA<SlotFullException>()));

    final data = (await db.collection('bookings').doc('b1').get()).data()!;
    expect(data['slotId'], oldSlot);
    expect(await seats(oldSlot), ['b1']);
    expect(await seats(newSlot), ['x1', 'x2']);
  });

  test('jadwal yang sama tidak menulis apa pun', () async {
    await seedBooking('b1');
    expect(await service.rescheduleBooking('b1', date: oldDay, time: '09:00'),
        isFalse);
    expect((await db.collection('notifications').get()).docs, isEmpty);
  });

  test('booking yang sudah diproses tidak bisa dipindah', () async {
    await seedBooking('b1', status: BookingStatus.inspection);
    await expectLater(
        service.rescheduleBooking('b1', date: newDay, time: '10:00'),
        throwsA(isA<BookingNotReschedulableException>()));
    expect(await seats(oldSlot), ['b1']);
  });

  test('walk-in tanpa slot cukup berganti tanggal dan jam', () async {
    await seedBooking('w1', withSlot: false);
    expect(await service.rescheduleBooking('w1', date: newDay, time: '10:00'),
        isTrue);
    final data = (await db.collection('bookings').doc('w1').get()).data()!;
    expect(data.containsKey('slotId'), isFalse);
    expect(data['bookingTime'], '10:00 WIB');
    expect((await db.collection('bookingSlots').get()).docs, isEmpty);
  });

  test('walk-in dengan jadwal sama tidak dianggap pindah', () async {
    await seedBooking('w1', withSlot: false);
    expect(await service.rescheduleBooking('w1', date: oldDay, time: '09:00'),
        isFalse);
  });

  test('notifikasi menyebut hari dan jam baru', () {
    expect(rescheduleNotification('', newDay, '10:00 WIB').message,
        'Booking Anda dipindahkan bengkel ke Selasa, 12 Jan 2027 pukul 10:00 WIB.');
  });

  test('tanggal bawaan melewati hari Minggu', () {
    expect(firstRescheduleDate(DateTime(2027, 1, 10)), DateTime(2027, 1, 11));
    expect(firstRescheduleDate(DateTime(2027, 1, 11)), DateTime(2027, 1, 11));
  });
}
