import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/firebase_backend.dart';

class NotificationPreferenceService {
  static const preferenceKey = 'notifications_enabled';

  static String _userCacheKey(String uid) => '${preferenceKey}_$uid';

  static Future<bool> isEnabled() async {
    final preferences = await SharedPreferences.getInstance();
    if (Firebase.apps.isEmpty) {
      return preferences.getBool(preferenceKey) ?? true;
    }

    final user = FirebaseBackend.auth.currentUser;
    if (user == null) {
      return preferences.getBool(preferenceKey) ?? true;
    }

    final cacheKey = _userCacheKey(user.uid);
    try {
      final doc = await FirebaseBackend.firestore
          .collection('users')
          .doc(user.uid)
          .get();
      final remote = doc.data()?['notificationsEnabled'];
      if (remote is bool) {
        await preferences.setBool(cacheKey, remote);
        await preferences.setBool(preferenceKey, remote);
        return remote;
      }
    } catch (_) {
      // Fall back to cached preference if temporarily offline.
    }
    return preferences.getBool(cacheKey) ??
        preferences.getBool(preferenceKey) ??
        true;
  }

  static Future<void> setEnabled(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setBool(preferenceKey, enabled);
    if (!saved) throw StateError('Penyimpanan pengaturan ditolak.');

    if (Firebase.apps.isEmpty) return;
    final user = FirebaseBackend.auth.currentUser;
    if (user == null) return;

    await preferences.setBool(_userCacheKey(user.uid), enabled);
    await FirebaseBackend.firestore.collection('users').doc(user.uid).update({
      'notificationsEnabled': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
