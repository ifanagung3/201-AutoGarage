import '../core/config/firebase_backend.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminSeedService {
  static final AdminSeedService instance = AdminSeedService._internal();
  AdminSeedService._internal();

  final FirebaseFirestore _db = FirebaseBackend.firestore;

  /// Seed Default Firestore Data (Services & Promos) if empty
  Future<void> seedDefaultData() async {
    // 1. Seed Services Catalog
    final serviceSnapshot = await _db.collection('services').get();
    if (serviceSnapshot.docs.isEmpty) {
      final defaultServices = [
        {
          'id': 'servis-rutin-berkala',
          'name': 'Servis Rutin Berkala',
          'description': 'Ganti oli, filter, dan pemeriksaan umum 20 titik',
          'basePrice': 150000
        },
        {
          'id': 'tune-up-mesin',
          'name': 'Tune Up Mesin',
          'description':
              'Pembersihan injector, pembersihan throttle body & ganti busi',
          'basePrice': 300000
        },
        {
          'id': 'ac-service',
          'name': 'AC Service',
          'description':
              'Pembersihan evaporator, penggantian oli kompresor & isi freon',
          'basePrice': 200000
        },
        {
          'id': 'ganti-ban-balancing',
          'name': 'Ganti Ban & Balancing',
          'description': 'Ganti ban baru, balancing, dan spooring 4 roda',
          'basePrice': 400000
        },
      ];

      // Fixed IDs: a concurrent/repeated seed overwrites instead of duplicating.
      for (final service in defaultServices) {
        final data = {...service}..remove('id');
        await _db.collection('services').doc(service['id'] as String).set({
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }

    // 2. Seed Promos
    final promoSnapshot = await _db.collection('promos').get();
    if (promoSnapshot.docs.isEmpty) {
      final defaultPromos = [
        {
          'id': 'SERVIS20',
          'title': 'Diskon 20% Servis Rutin',
          'code': 'SERVIS20',
          'discount': '20%',
          'isActive': true
        },
        {
          'id': 'CUCIGRATIS',
          'title': 'Gratis Cuci Mobil',
          'code': 'CUCIGRATIS',
          'discount': '100%',
          'isActive': true
        },
        {
          'id': 'TUNEUP10',
          'title': 'Diskon 10% Tune Up',
          'code': 'TUNEUP10',
          'discount': '10%',
          'isActive': true
        },
      ];

      for (final promo in defaultPromos) {
        final data = {...promo}..remove('id');
        await _db.collection('promos').doc(promo['id'] as String).set({
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }
  }
}
