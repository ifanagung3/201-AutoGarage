import '../core/config/firebase_backend.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../core/utils/data_parse.dart';
import '../models/booking_model.dart';
import 'garage_diagnostics.dart';

/// Jumlah mobil yang bisa dilayani bengkel pada satu jam yang sama.
const slotCapacity = 2;

/// Jam layanan yang bisa dipesan pelanggan.
const bookingTimeSlots = [
  '08:00',
  '09:00',
  '10:00',
  '11:00',
  '13:00',
  '14:00',
  '15:00',
  '16:00',
];

/// Tanggal booking disimpan sebagai tengah malam waktu lokal.
DateTime bookingDay(DateTime date) => DateTime(date.year, date.month, date.day);

/// Tanggal booking yang disimpan: pukul 12:00 WIB (05:00 UTC) pada tanggal
/// kalender yang dipilih. Tanggal lokalnya tetap sama di zona UTC-5 s/d
/// UTC+14 (termasuk WIB, WITA, WIT), dan firestore.rules menghitung tanggal
/// WIB yang sama untuk mencocokkan ID slot.
DateTime storedBookingDate(DateTime calendarDate) =>
    DateTime.utc(calendarDate.year, calendarDate.month, calendarDate.day, 5);

/// ID dokumen `bookingSlots` untuk satu tanggal dan jam. Aturan Firestore
/// menghitung ulang tanggal WIB (`YYYY-MM-DD`) dari `bookingDate`, sehingga
/// satu hari kalender hanya punya satu dokumen per jam: `<YYYY-MM-DD>_<HH:mm>`.
String slotIdFor(DateTime date, String time) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-${d}_${time.split(' ').first}';
}

/// Jumlah booking yang boleh berjalan bersamaan untuk satu pelanggan.
/// Sama dengan batas di firestore.rules (`activeBookingIds`).
const maxActiveBookings = 2;

/// Booking ditolak karena aturan bengkel; [message] ditampilkan apa adanya.
abstract class BookingRejectedException implements Exception {
  String get message;
  @override
  String toString() => message;
}

class SlotFullException extends BookingRejectedException {
  SlotFullException(this.time);
  final String time;
  @override
  String get message =>
      'Jam ${time.split(' ').first} sudah penuh. Silakan pilih jam lain.';
}

class BookingNotReschedulableException extends BookingRejectedException {
  @override
  String get message => 'Jadwal hanya bisa diubah selama booking masih '
      'Menunggu.';
}

/// Status booking di server sudah bukan yang dilihat pengguna di layar, mis.
/// pelanggan membatalkan saat admin menekan Terima. [status] null berarti
/// booking sudah dihapus.
class BookingChangedException extends BookingRejectedException {
  BookingChangedException(this.status);
  final String? status;
  @override
  String get message => status == null
      ? 'Booking ini sudah dihapus.'
      : 'Perubahan tidak disimpan karena status booking sudah menjadi '
          '$status.';
}

class ActiveBookingLimitException extends BookingRejectedException {
  @override
  String get message => 'Kamu sudah punya $maxActiveBookings booking aktif. '
      'Tunggu salah satunya selesai atau batalkan dulu.';
}

class BookingService {
  static final BookingService instance = BookingService._internal();
  BookingService._internal()
      : _firestore = null,
        _firebaseAuth = null;

  BookingService.withDependencies({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  })  : _firestore = firestore,
        _firebaseAuth = auth;

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _firebaseAuth;

  FirebaseFirestore get _db => _firestore ?? FirebaseBackend.firestore;
  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseBackend.auth;

  String? get currentUserId => _auth.currentUser?.uid;

  /// Fetch user phone from Firestore profile (fallback to FirebaseAuth phone).
  Future<String> _getUserPhone(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      final phone = doc.data()?['phone'] as String?;
      if (phone != null && phone.trim().isNotEmpty) return phone.trim();
    } catch (_) {}
    return _auth.currentUser?.phoneNumber ?? '-';
  }

  /// Submit New Booking
  Future<String> createBooking({
    required String vehicleName,
    required String vehiclePlat,
    required int vehicleYear,
    required int vehicleKm,
    required String serviceName,
    String? serviceOption,
    required DateTime bookingDate,
    required String bookingTime,
    required double estimatedCost,
    double? predictedCost,
    String? notes,
    // Booking walk-in dari admin tidak ikut kuota per jam.
    bool enforceCapacity = true,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Pengguna harus masuk sebelum membuat booking.');
    }
    final uid = user.uid;
    final name = user.displayName ?? 'Pelanggan';
    // Fetch phone from Firestore so it is always up-to-date.
    final phone = await _getUserPhone(uid);

    final docRef = _db.collection('bookings').doc();
    final newBooking = BookingModel(
      id: docRef.id,
      userId: uid,
      userName: name,
      userPhone: phone,
      vehicleName: vehicleName,
      vehiclePlat: vehiclePlat,
      vehicleYear: vehicleYear,
      vehicleKm: vehicleKm,
      serviceName: serviceName,
      serviceOption: serviceOption,
      bookingDate: storedBookingDate(bookingDate),
      bookingTime: bookingTime,
      estimatedCost: estimatedCost,
      predictedCost: predictedCost,
      status: BookingStatus.waiting,
      currentStep: 1,
      totalSteps: 5,
      notes: notes,
      createdAt: DateTime.now(),
    );

    if (!enforceCapacity) {
      await docRef.set(newBooking.toFirestore());
      return docRef.id;
    }

    // Booking, kursinya di slot, dan jatah booking aktif pelanggan disimpan
    // bersama: dua pelanggan yang memesan jam yang sama secara bersamaan
    // tidak bisa sama-sama lolos, dan satu akun tidak bisa memborong jadwal.
    final slotId = slotIdFor(bookingDate, bookingTime);
    final slotRef = _db.collection('bookingSlots').doc(slotId);
    final userRef = _db.collection('users').doc(uid);
    // Bila pelanggan lain mengubah slot di antara baca dan tulis transaksi,
    // aturan menolak tulisan yang dihitung dari data lama. Coba lagi selama
    // kursi masih ada; bila penuh, beri tahu pelanggan.
    // Percobaan terakhir tanpa prediksi: aturan server yang belum mengenal
    // predictedCost tidak boleh menggagalkan booking.
    for (var attempt = 1;; attempt++) {
      final data = newBooking.toFirestore();
      if (attempt == _bookingAttempts) data.remove('predictedCost');
      try {
        await _db.runTransaction((tx) async {
          final slot = await tx.get(slotRef);
          final profile = await tx.get(userRef);
          if (!profile.exists) {
            throw StateError('Profil pelanggan belum tersedia.');
          }
          // Booking yang sudah selesai, batal, atau dihapus admin tidak lagi
          // memakai jatah; ID-nya dibuang dari daftar di tulisan yang sama.
          final stillActive = <String>[];
          for (final id in activeBookingIdsOf(profile.data())) {
            final held = await tx.get(_db.collection('bookings').doc(id));
            if (BookingStatus.active.contains(held.data()?['status'])) {
              stillActive.add(id);
            }
          }
          final taken = slotBookingIds(slot.data());
          if (taken.length >= slotCapacity) {
            throw SlotFullException(bookingTime);
          }
          if (stillActive.length >= maxActiveBookings) {
            throw ActiveBookingLimitException();
          }
          // firestore.rules mewajibkan nama pemesan sama dengan nama di
          // profil; displayName akun login bisa berbeda (mis. nama Google).
          final profileName = profile.data()?['name'];
          tx.set(docRef, {
            ...data,
            if (profileName is String) 'userName': profileName,
            'slotId': slotId,
          });
          tx.set(slotRef, {
            'bookingIds': [...taken, docRef.id]
          });
          tx.update(userRef, {
            'activeBookingIds': [...stillActive, docRef.id]
          });
        });
        return docRef.id;
      } on FirebaseException catch (error) {
        if (error.code != 'permission-denied') rethrow;
        final latest = await slotRef.get();
        if (slotBookingIds(latest.data()).length >= slotCapacity) {
          throw SlotFullException(bookingTime);
        }
        if (attempt >= _bookingAttempts) rethrow;
      }
    }
  }

  static const _bookingAttempts = 3;

  /// Mengembalikan jatah booking aktif setelah pelanggan membatalkan
  /// bookingnya sendiri. Bila gagal, jatah dibersihkan otomatis saat
  /// pelanggan membuat booking berikutnya.
  Future<void> _releaseActiveQuota(String bookingId, Object? userId) async {
    if (userId is! String || userId != currentUserId) return;
    try {
      await _db.collection('users').doc(userId).update({
        'activeBookingIds': FieldValue.arrayRemove([bookingId]),
      });
    } catch (error) {
      GarageDiagnostics.log(
          'bookings.releaseQuotaError', {'type': error.runtimeType.toString()});
    }
  }

  /// Jumlah booking per jam pada [date], untuk mematikan jam yang penuh.
  Future<Map<String, int>> getSlotUsage(DateTime date) async {
    final ids = {for (final t in bookingTimeSlots) slotIdFor(date, t): t};
    final snapshot = await _db
        .collection('bookingSlots')
        .where(FieldPath.documentId, whereIn: ids.keys.toList())
        .get();
    return {
      for (final doc in snapshot.docs)
        if (ids[doc.id] != null)
          ids[doc.id]!: slotBookingIds(doc.data()).length,
    };
  }

  /// Jumlah semua booking seorang pelanggan (agregasi di server).
  Future<int> countCustomerBookings(String userId) async {
    final snapshot = await _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  /// Mengosongkan kursi booking yang dibatalkan. Bila gagal, kursi tetap
  /// terpakai: lebih aman daripada jadwal yang kelebihan mobil.
  Future<void> _releaseSlot(String bookingId, Object? slotId) async {
    if (slotId is! String || slotId.isEmpty) return;
    try {
      await _db.collection('bookingSlots').doc(slotId).update({
        'bookingIds': FieldValue.arrayRemove([bookingId]),
      });
    } catch (error) {
      GarageDiagnostics.log(
          'bookings.releaseSlotError', {'type': error.runtimeType.toString()});
    }
  }

  /// Get Stream of Active Bookings for User
  Stream<List<BookingModel>> streamActiveBookings() {
    return _streamCustomerBookings('active', BookingStatus.active);
  }

  /// Get Stream of Completed Booking History for User
  Stream<List<BookingModel>> streamBookingHistory() {
    return _streamCustomerBookings('history', BookingStatus.history);
  }

  Stream<List<BookingModel>> _streamCustomerBookings(
    String screen,
    List<String> statuses,
  ) async* {
    final uid = currentUserId;
    final watch = Stopwatch()..start();
    GarageDiagnostics.log('bookings.subscribe', {
      'screen': screen,
      'signedIn': uid != null,
    });
    if (uid == null) {
      GarageDiagnostics.log('bookings.noSession', {'screen': screen});
      yield [];
      return;
    }
    var received = false;
    final timer = GarageDiagnostics.enabled
        ? Timer(const Duration(seconds: 10), () {
            if (!received) {
              GarageDiagnostics.log('bookings.waiting',
                  {'screen': screen, 'elapsedMs': watch.elapsedMilliseconds});
            }
          })
        : null;
    try {
      await for (final snapshot in _db
          .collection('bookings')
          .where('userId', isEqualTo: uid)
          .snapshots(includeMetadataChanges: GarageDiagnostics.enabled)) {
        received = true;
        timer?.cancel();
        final all = <BookingModel>[];
        for (final doc in snapshot.docs) {
          try {
            all.add(BookingModel.fromFirestore(doc.data(), doc.id));
          } catch (error) {
            // Satu dokumen rusak dilewati; sisanya tetap tampil.
            GarageDiagnostics.log('bookings.parseError', {
              'screen': screen,
              'type': error.runtimeType.toString(),
              'fieldTypes': {
                for (final field in [
                  'status',
                  'bookingDate',
                  'createdAt',
                  'estimatedCost',
                  'vehicleYear',
                  'vehicleKm',
                  'currentStep'
                ])
                  field: doc.data()[field]?.runtimeType.toString() ?? 'null',
              },
            });
          }
        }
        final list = all.where((b) => statuses.contains(b.status)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        GarageDiagnostics.log('bookings.snapshot', {
          'screen': screen,
          'elapsedMs': watch.elapsedMilliseconds,
          'fromCache': snapshot.metadata.isFromCache,
          'pendingWrites': snapshot.metadata.hasPendingWrites,
          'documents': all.length,
          'visible': list.length,
          'sessionChanged': currentUserId != uid,
          'statusCounts': {
            for (final status in BookingStatus.all)
              status: all.where((b) => b.status == status).length,
            'unknown':
                all.where((b) => !BookingStatus.all.contains(b.status)).length,
          },
        });
        yield list;
      }
    } catch (error) {
      GarageDiagnostics.log('bookings.error', {
        'screen': screen,
        'elapsedMs': watch.elapsedMilliseconds,
        'type': error.runtimeType.toString(),
        if (error is FirebaseException) 'code': error.code,
      });
      rethrow;
    } finally {
      timer?.cancel();
      GarageDiagnostics.log('bookings.cancel', {'screen': screen});
    }
  }

  /// Admin: semua booking yang masih dikerjakan (Menunggu sampai Quality
  /// Check), tanpa batas. Jumlahnya dibatasi kapasitas bengkel, dan booking
  /// aktif yang sudah lama tidak boleh tersembunyi dari admin dan mekanik.
  Stream<List<BookingModel>> streamActiveBookingsForAdmin() {
    return _db
        .collection('bookings')
        .where('status', whereIn: BookingStatus.active)
        .snapshots()
        .map((snapshot) => parseBookings(
            snapshot.docs.map((doc) => (id: doc.id, data: doc.data())))
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  /// Admin: ringkasan dashboard dari seluruh koleksi lewat aggregate query
  /// Firestore, jadi dokumen booking tidak diunduh satu per satu. Dihitung
  /// ulang setiap kali daftar booking aktif berubah: booking baru, status
  /// maju, selesai, atau dibatalkan.
  Stream<DashboardStats> streamDashboardStats() {
    final bookings = _db.collection('bookings');
    return streamActiveBookingsForAdmin().asyncMap((active) async {
      final (all, done) = await (
        bookings.count().get(),
        bookings
            .where('status', isEqualTo: BookingStatus.completed)
            .aggregate(count(), sum('estimatedCost'))
            .get(),
      ).wait;
      return DashboardStats(
        total: all.count ?? 0,
        pending: active.where((b) => b.status == BookingStatus.waiting).length,
        processing: active
            .where((b) => BookingStatus.processing.contains(b.status))
            .length,
        completed: done.count ?? 0,
        revenue: done.getSum('estimatedCost') ?? 0,
      );
    });
  }

  /// Admin: [limit] booking terbaru dari semua status. Riwayat dimuat per
  /// halaman lewat tombol "Muat lebih banyak" yang menaikkan [limit].
  Stream<List<BookingModel>> streamAllBookings({int limit = adminPageSize}) {
    return _db
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => parseBookings(
            snapshot.docs.map((doc) => (id: doc.id, data: doc.data()))));
  }

  /// Admin: [limit] booking yang dibuat sebelum [after], terbaru di atas.
  /// Hanya halaman baru yang dibaca dari server, bukan halaman sebelumnya.
  /// Urutan cadangan memakai ID dokumen supaya booking dengan waktu dibuat
  /// yang sama tidak terlewat atau terbaca dua kali.
  Future<List<BookingModel>> getBookingsAfter(BookingModel after,
      {int limit = adminPageSize}) async {
    final snapshot = await _db
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .startAfter([Timestamp.fromDate(after.createdAt), after.id])
        .limit(limit)
        .get();
    return parseBookings(
        snapshot.docs.map((doc) => (id: doc.id, data: doc.data())));
  }

  /// Admin mengubah status booking dari [from], yaitu status yang terlihat
  /// di layar saat tombol ditekan. Bila di server statusnya sudah lain,
  /// tidak ada yang ditulis dan [BookingChangedException] dilempar.
  Future<void> updateBookingStatus(
    String bookingId,
    String newStatus,
    int step, {
    required String from,
  }) async {
    final data = await _changeStatus(bookingId, newStatus, step,
        isAllowed: (current) => current == from);
    if (data == null) return;
    if (newStatus == BookingStatus.cancelled) {
      await _releaseSlot(bookingId, data['slotId']);
    }
    final note = statusNotification(newStatus, _bookingLabel(data));
    if (note != null) await _notifyCustomer(data['userId'], note);
  }

  /// Membaca status terbaru dan menulis yang baru dalam satu transaksi,
  /// supaya perubahan orang lain di antaranya tidak tertimpa. Mengembalikan
  /// data booking sebelum diubah, atau null bila statusnya memang sudah
  /// [newStatus] (mis. tombol tertekan dua kali).
  Future<Map<String, dynamic>?> _changeStatus(
    String bookingId,
    String newStatus,
    int step, {
    required bool Function(String current) isAllowed,
  }) {
    final ref = _db.collection('bookings').doc(bookingId);
    return _db.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null) throw BookingChangedException(null);
      // Bawaan yang sama dengan BookingModel.fromFirestore.
      final current = asString(data['status'], fallback: BookingStatus.waiting);
      if (current == newStatus) return null;
      if (!isAllowed(current)) throw BookingChangedException(current);
      tx.update(ref, {'status': newStatus, 'currentStep': step});
      return data;
    });
  }

  /// Admin mengubah estimasi biaya; pelanggan diberi tahu.
  Future<void> updateEstimatedCost(BookingModel booking, num newCost) async {
    await _db.collection('bookings').doc(booking.id).update({
      'estimatedCost': newCost,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _notifyCustomer(
        booking.userId,
        costNotification(
            '${booking.serviceName} (${booking.vehiclePlat})', newCost));
  }

  String _bookingLabel(Map<String, dynamic>? data) {
    final service = data?['serviceName'];
    final plat = data?['vehiclePlat'];
    return [
      if (service is String && service.isNotEmpty) service,
      if (plat is String && plat.isNotEmpty) '($plat)',
    ].join(' ');
  }

  /// Notifikasi ke pelanggan. Tidak boleh menggagalkan perubahan booking
  /// yang sudah tersimpan, jadi kegagalannya hanya dicatat.
  Future<void> _notifyCustomer(
      Object? userId, ({String title, String message}) note) async {
    if (userId is! String || userId.isEmpty || userId == currentUserId) {
      return; // booking walk-in milik admin sendiri
    }
    try {
      await _db.collection('notifications').add({
        'userId': userId,
        'title': note.title,
        'message': note.message,
        'category': 'Booking',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      GarageDiagnostics.log(
          'bookings.notifyError', {'type': error.runtimeType.toString()});
    }
  }

  /// Membatalkan booking yang masih aktif (pelanggan atau admin). Isi [from]
  /// bila pembatalan hanya boleh dari satu status, mis. pelanggan hanya
  /// selama booking masih Menunggu.
  Future<void> cancelBooking(String bookingId, {String? from}) async {
    final data = await _changeStatus(bookingId, BookingStatus.cancelled, 0,
        isAllowed: (current) => from == null
            ? BookingStatus.active.contains(current)
            : current == from);
    if (data == null) return;
    await _releaseSlot(bookingId, data['slotId']);
    await _releaseActiveQuota(bookingId, data['userId']);
    // Dibatalkan admin: pelanggan diberi tahu (pembatalan sendiri dilewati).
    final note =
        statusNotification(BookingStatus.cancelled, _bookingLabel(data));
    if (note != null) await _notifyCustomer(data['userId'], note);
  }

  /// Admin memindahkan booking yang masih Menunggu ke [date] jam [time]
  /// (mis. `09:00`).
  ///
  /// Booking pelanggan memegang kursi di `bookingSlots`: kursi lama dilepas
  /// dan kursi baru diambil dalam satu transaksi bersama tanggal, jam, dan
  /// `slotId` booking, jadi kuota per jam tetap akurat. Booking walk-in tidak
  /// ikut kuota, sehingga cukup tanggal dan jamnya yang diganti.
  /// Mengembalikan `false` bila jadwalnya sama dengan yang sekarang.
  Future<bool> rescheduleBooking(
    String bookingId, {
    required DateTime date,
    required String time,
  }) async {
    final bookingRef = _db.collection('bookings').doc(bookingId);
    final bookingTime = '${time.split(' ').first} WIB';
    final storedDate = storedBookingDate(date);
    final newSlotId = slotIdFor(date, bookingTime);
    Map<String, dynamic>? before;

    final moved = await _db.runTransaction((tx) async {
      final data = (await tx.get(bookingRef)).data();
      if (data == null) throw StateError('Booking tidak ditemukan.');
      if (data['status'] != BookingStatus.waiting) {
        throw BookingNotReschedulableException();
      }
      before = data;
      final oldSlotId = data['slotId'];
      final unchanged = oldSlotId is String
          ? oldSlotId == newSlotId
          : data['bookingTime'] == bookingTime &&
              ((data['bookingDate'] as Timestamp?)
                      ?.toDate()
                      .isAtSameMomentAs(storedDate) ??
                  false);
      if (unchanged) return false;

      final updates = <String, dynamic>{
        'bookingDate': Timestamp.fromDate(storedDate),
        'bookingTime': bookingTime,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (oldSlotId is String) {
        final oldSlotRef = _db.collection('bookingSlots').doc(oldSlotId);
        final newSlotRef = _db.collection('bookingSlots').doc(newSlotId);
        final oldSlot = await tx.get(oldSlotRef);
        final taken = slotBookingIds((await tx.get(newSlotRef)).data());
        if (taken.length >= slotCapacity) throw SlotFullException(bookingTime);
        if (oldSlot.exists) {
          tx.set(oldSlotRef, {
            'bookingIds': slotBookingIds(oldSlot.data())
                .where((id) => id != bookingId)
                .toList()
          });
        }
        tx.set(newSlotRef, {
          'bookingIds': [...taken, bookingId]
        });
        updates['slotId'] = newSlotId;
      }
      tx.update(bookingRef, updates);
      return true;
    });

    if (moved) {
      await _notifyCustomer(before?['userId'],
          rescheduleNotification(_bookingLabel(before), date, bookingTime));
    }
    return moved;
  }

  /// Admin: Patch userName and userPhone for a manually-created booking.
  /// Called right after createBooking() when an admin adds a walk-in customer.
  Future<void> patchManualBookingContact({
    required String bookingId,
    required String userName,
    required String userPhone,
  }) async {
    final updates = <String, dynamic>{};
    if (userName.isNotEmpty) updates['userName'] = userName;
    if (userPhone.isNotEmpty) updates['userPhone'] = userPhone;
    if (updates.isEmpty) return;
    await _db.collection('bookings').doc(bookingId).update(updates);
  }
}

/// Membaca banyak booking sekaligus; dokumen yang tidak bisa dibaca dilewati
/// dan dicatat, supaya satu dokumen rusak tidak menggagalkan seluruh daftar.
List<BookingModel> parseBookings(
    Iterable<({String id, Map<String, dynamic> data})> docs) {
  final result = <BookingModel>[];
  for (final doc in docs) {
    try {
      result.add(BookingModel.fromFirestore(doc.data, doc.id));
    } catch (error) {
      GarageDiagnostics.log('bookings.parseError', {
        'type': error.runtimeType.toString(),
      });
    }
  }
  return result;
}

/// Jumlah data per halaman di layar admin.
const adminPageSize = 50;

/// Angka di dashboard admin.
class DashboardStats {
  const DashboardStats({
    required this.total,
    required this.pending,
    required this.processing,
    required this.completed,
    required this.revenue,
  });

  final int total;
  final int pending;
  final int processing;
  final int completed;

  /// Jumlah biaya booking berstatus Selesai.
  final double revenue;
}

/// Booking aktif (lengkap) digabung dengan halaman booking terbaru, tanpa
/// duplikat, terbaru di atas. Bila keduanya memuat booking yang sama, versi
/// dari daftar aktif yang dipakai.
List<BookingModel> mergeAdminBookings(
    List<BookingModel> active, List<BookingModel> recent) {
  final byId = {
    for (final b in recent) b.id: b,
    for (final b in active) b.id: b,
  };
  return byId.values.toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}

/// Daftar ID booking yang memakai satu slot; data rusak dianggap kosong.
List<String> slotBookingIds(Map<String, dynamic>? data) =>
    _stringIds(data?['bookingIds']);

/// ID booking aktif yang tercatat di profil pelanggan (`activeBookingIds`).
List<String> activeBookingIdsOf(Map<String, dynamic>? data) =>
    _stringIds(data?['activeBookingIds']);

List<String> _stringIds(Object? ids) => ids is List
    ? [
        for (final id in ids)
          if (id is String) id
      ]
    : const [];

/// Isi notifikasi untuk perubahan status; `null` bila tidak perlu dikirim.
({String title, String message})? statusNotification(
    String status, String booking) {
  final what = booking.isEmpty ? 'Booking Anda' : 'Booking $booking';
  return switch (status) {
    BookingStatus.inspection => (
        title: 'Kendaraan sedang diperiksa',
        message: '$what sedang dalam pengecekan awal oleh mekanik.',
      ),
    BookingStatus.inProgress => (
        title: 'Servis sedang dikerjakan',
        message: '$what sedang dikerjakan mekanik.',
      ),
    BookingStatus.qualityCheck => (
        title: 'Tahap quality check',
        message: '$what sedang dicek ulang sebelum diserahkan.',
      ),
    BookingStatus.completed => (
        title: 'Servis selesai',
        message: '$what sudah selesai. Kendaraan siap diambil.',
      ),
    BookingStatus.cancelled => (
        title: 'Booking dibatalkan',
        message: '$what dibatalkan oleh bengkel.',
      ),
    _ => null,
  };
}

/// Isi notifikasi saat estimasi biaya diubah admin.
({String title, String message}) costNotification(String booking, num cost) {
  final rupiah =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
          .format(cost);
  return (
    title: 'Estimasi biaya diperbarui',
    message: 'Estimasi biaya $booking sekarang $rupiah.',
  );
}

/// Isi notifikasi saat admin memindahkan jadwal booking.
({String title, String message}) rescheduleNotification(
    String booking, DateTime date, String time) {
  final what = booking.isEmpty ? 'Booking Anda' : 'Booking $booking';
  final day = DateFormat('EEEE, d MMM yyyy', 'id_ID').format(date);
  return (
    title: 'Jadwal servis diubah',
    message: '$what dipindahkan bengkel ke $day pukul $time.',
  );
}
