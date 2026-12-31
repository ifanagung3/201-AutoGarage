import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'firebase_web_options.dart';

/// Single access point for the Firebase project configured in
/// google-services.json / GoogleService-Info.plist, or [firebaseWebOptions]
/// on the web.
class FirebaseBackend {
  static FirebaseApp get app => Firebase.app();
  static FirebaseAuth get auth => FirebaseAuth.instanceFor(app: app);
  static FirebaseFirestore get firestore =>
      FirebaseFirestore.instanceFor(app: app);

  static Future<void> initialize() =>
      Firebase.initializeApp(options: kIsWeb ? firebaseWebOptions : null);
}
