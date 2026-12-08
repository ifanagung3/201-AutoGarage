// Tes untuk perbaikan audit poin 9 sampai 14.
// ignore_for_file: subtype_of_sealed_class

import 'package:auto_garage_201/models/booking_model.dart';
import 'package:auto_garage_201/widgets/app_controller_scope.dart';
import 'package:auto_garage_201/screens/admin/admin_pelanggan_screen.dart';
import 'package:auto_garage_201/screens/admin/admin_shell.dart';
import 'package:auto_garage_201/screens/booking/estimasi_biaya_screen.dart';
import 'package:auto_garage_201/screens/main/status_servis_screen.dart';
import 'package:auto_garage_201/services/booking_service.dart';
import 'package:auto_garage_201/services/user_profile_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'support/local_test_fonts.dart';

// Firestore palsu yang hanya bisa membaca satu dokumen users/{uid}.
class _Db extends Fake implements FirebaseFirestore {
  _Db(this.profile, {this.fail = false});
  final Map<String, dynamic>? profile;
  final bool fail;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Col(this);
}

class _Col extends Fake implements CollectionReference<Map<String, dynamic>> {
  _Col(this.db);
  final _Db db;
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) => _Doc(db);
}

class _Doc extends Fake implements DocumentReference<Map<String, dynamic>> {
  _Doc(this.db);
  final _Db db;
  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? o]) async {
    if (db.fail) throw FirebaseException(plugin: 'firestore', code: 'x');
    return _Snap(db.profile);
  }
}

class _Snap extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snap(this._data);
  final Map<String, dynamic>? _data;
  @override
  Map<String, dynamic>? data() => _data;
}

BookingModel _booking(String id, String status) => BookingModel.fromFirestore({
      'userId': 'u1',
      'userName': 'Budi',
      'vehicleName': 'Avanza',
      'vehiclePlat': 'B 1 AG',
      'vehicleYear': 2020,
      'vehicleKm': 1000,
      'serviceName': 'Servis Berkala',
      'bookingDate': DateTime(2026, 12, 8),
      'bookingTime': '09:00 WIB',
      'estimatedCost': 350000,
      'status': status,
      'currentStep': 1,
      'totalSteps': 5,
      'createdAt': DateTime(2026, 12, 5),
    }, id);

void phone(WidgetTester tester, {double width = 390, double height = 844}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    configureLocalTestFonts(binding);
    await initializeDateFormatting('id_ID');
  });

  group('#9 data pelanggan', () {
    testWidgets('menu Lainnya admin membuka Data Pelanggan', (tester) async {
      // HP kecil: menu dengan 3 item harus tetap muat.
      phone(tester, width: 360, height: 640);
      final router = GoRouter(initialLocation: '/admin', routes: [
        ShellRoute(
          builder: (_, __, child) => AdminShell(child: child),
          routes: [
            GoRoute(
                path: '/admin',
                name: 'adminDashboard',
                builder: (_, __) => const Text('DASBOR')),
            GoRoute(
                path: '/admin/pelanggan',
                name: 'adminCustomers',
                builder: (_, __) => const Text('HALAMAN PELANGGAN')),
            GoRoute(
                path: '/admin/estimasi',
                name: 'adminEstimates',
                builder: (_, __) => const SizedBox()),
            GoRoute(
                path: '/admin/promo',
                name: 'adminPromos',
                builder: (_, __) => const SizedBox()),
          ],
        ),
      ]);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lainnya'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data Pelanggan'));
      await tester.pumpAndSettle();
      expect(find.text('HALAMAN PELANGGAN'), findsOneWidget);
    });

    testWidgets('menu Lainnya tidak meluber di HP landscape', (tester) async {
      phone(tester, width: 844, height: 390);
      final router = GoRouter(initialLocation: '/admin', routes: [
        ShellRoute(
          builder: (_, __, child) => AdminShell(child: child),
          routes: [
            GoRoute(
                path: '/admin',
                name: 'adminDashboard',
                builder: (_, __) => const SizedBox()),
          ],
        ),
      ]);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lainnya'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('detail pelanggan menampilkan jumlah booking sebenarnya',
        (tester) async {
      final asked = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: AdminPelangganScreen(
          customersStream: Stream.value([
            {'id': 'c1', 'name': 'Budi Santoso', 'email': 'budi@contoh.id'}
          ]),
          bookingCount: (uid) async {
            asked.add(uid);
            return 7;
          },
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.info_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(asked, ['c1']);
      expect(find.text('7'), findsOneWidget);
    });
  });

  group('#10 notifikasi update admin', () {
    test('setiap tahap admin punya pesan; Menunggu tidak dikirim', () {
      for (final status in [
        BookingStatus.inspection,
        BookingStatus.inProgress,
        BookingStatus.qualityCheck,
        BookingStatus.completed,
        BookingStatus.cancelled,
      ]) {
        final note = statusNotification(status, 'Servis Berkala (B 1 AG)')!;
        expect(note.title, isNotEmpty);
        expect(note.message, contains('Servis Berkala (B 1 AG)'));
        // Batas firestore.rules untuk notifikasi.
        expect(note.title.length, lessThanOrEqualTo(120));
        expect(note.message.length, lessThanOrEqualTo(1000));
      }
      expect(statusNotification(BookingStatus.waiting, 'x'), isNull);
      expect(statusNotification(BookingStatus.completed, '')!.message,
          startsWith('Booking Anda'));
    });

    test('pesan biaya memakai format rupiah', () {
      expect(costNotification('Tune Up (B 1 AG)', 1250000).message,
          'Estimasi biaya Tune Up (B 1 AG) sekarang Rp 1.250.000.');
    });
  });

  group('#11 batal booking pelanggan', () {
    testWidgets('booking Menunggu bisa dibatalkan setelah konfirmasi',
        (tester) async {
      phone(tester);
      final cancelled = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: StatusServisScreen(
          bookingsStream: Stream.value([_booking('b1', BookingStatus.waiting)]),
          cancelBooking: (id) async => cancelled.add(id),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Batalkan Booking'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Batalkan Booking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batalkan booking'));
      await tester.pumpAndSettle();
      expect(cancelled, ['b1']);
      expect(find.text('Booking dibatalkan.'), findsOneWidget);
    });

    testWidgets('booking yang sudah dikerjakan tidak bisa dibatalkan',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: StatusServisScreen(
          bookingsStream:
              Stream.value([_booking('b1', BookingStatus.inProgress)]),
          cancelBooking: (_) async {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Batalkan Booking'), findsNothing);
    });
  });

  group('#12 profil belum lengkap setelah login', () {
    test('akun baru (Google/Apple/email) diarahkan ke Lengkapi Profil',
        () async {
      expect(
          await UserProfileService.customerHomeRoute('u',
              firestore: _Db({'profileCompleted': false})),
          'completeProfile');
    });

    test('profil lengkap, profil lama tanpa tanda, atau error ke Beranda',
        () async {
      for (final db in [
        _Db({'profileCompleted': true}),
        _Db({'name': 'Lama'}),
        _Db(null),
        _Db(null, fail: true),
      ]) {
        expect(await UserProfileService.customerHomeRoute('u', firestore: db),
            'home');
      }
    });
  });

  group('#13 kalkulator estimasi', () {
    test('tahun mengikuti tahun berjalan', () {
      final years = estimationYears(DateTime(2031, 3, 1));
      expect(years.first, 2031);
      expect(years.length, 20);
      expect(years.last, 2012);
    });

    test('setiap kategori kalkulator punya layanan katalog', () {
      for (final category in [
        'Servis Rutin',
        'Tune Up',
        'AC Service',
        'Ganti Ban',
        'Kaki-kaki',
        'Overhaul Mesin',
      ]) {
        expect(serviceForEstimation(category), isNotNull, reason: category);
      }
      expect(serviceForEstimation('Tidak ada'), isNull);
    });
  });

  group('#14 dispose controller dialog', () {
    testWidgets('controller tetap hidup selama animasi keluar lalu di-dispose',
        (tester) async {
      late TextEditingController ctrl;
      var disposed = false;

      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              ctrl = TextEditingController(text: 'B 1234 AG');
              ctrl.addListener(() {});
              showDialog<void>(
                context: context,
                builder: (ctx) => AppControllerScope(
                  controllers: [
                    ctrl,
                    _OnDispose(() => disposed = true),
                  ],
                  child: AlertDialog(
                    content: TextField(controller: ctrl),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Tutup'),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: const Text('Buka'),
          ),
        ),
      ));

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      expect(disposed, isFalse);

      await tester.tap(find.text('Tutup'));
      // Satu frame animasi keluar: tidak boleh crash karena dispose dini.
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(disposed, isTrue);
      expect(() => ctrl.addListener(() {}), throwsFlutterError);
    });
  });
}

class _OnDispose extends ChangeNotifier {
  _OnDispose(this.onDispose);
  final VoidCallback onDispose;
  @override
  void dispose() {
    onDispose();
    super.dispose();
  }
}
