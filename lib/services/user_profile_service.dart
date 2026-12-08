import '../core/config/firebase_backend.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Auth accounts and Firestore profiles are separate. Repair a missing profile
/// on login without overwriting an existing profile or its administrator role.
class UserProfileService {
  static Future<void> ensure(User user,
      {String? name, FirebaseFirestore? firestore}) async {
    final db = firestore ?? FirebaseBackend.firestore;
    final ref = db.collection('users').doc(user.uid);

    await db.runTransaction((transaction) async {
      final existing = await transaction.get(ref);
      if (existing.exists) return;

      transaction.set(ref, {
        'name': name ?? user.displayName ?? 'Pelanggan',
        'email': user.email ?? '',
        'phone': user.phoneNumber ?? '',
        'address': '',
        'role': 'user',
        'profileCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Rute pelanggan setelah masuk: `completeProfile` bila profilnya ditandai
  /// belum lengkap (akun baru dari email, Google, atau Apple), selain itu
  /// `home`. Profil lama tanpa tanda dan error baca tidak menghalangi masuk.
  static Future<String> customerHomeRoute(String uid,
      {FirebaseFirestore? firestore}) async {
    try {
      final db = firestore ?? FirebaseBackend.firestore;
      final doc = await db.collection('users').doc(uid).get();
      return doc.data()?['profileCompleted'] == false
          ? 'completeProfile'
          : 'home';
    } catch (_) {
      return 'home';
    }
  }
}
