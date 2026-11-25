import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// One Firebase app for all services, including the isolated local demo project.
class FirebaseBackend {
  static const useEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
  static const projectId = 'demo-autogarage';
  static const _hostOverride = String.fromEnvironment('FIREBASE_EMULATOR_HOST');

  static String get emulatorHost => _hostOverride.isNotEmpty
      ? _hostOverride
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';

  static FirebaseApp get app =>
      useEmulators ? Firebase.app(projectId) : Firebase.app();
  static FirebaseAuth get auth => FirebaseAuth.instanceFor(app: app);
  static FirebaseFirestore get firestore =>
      FirebaseFirestore.instanceFor(app: app);

  static Future<void> initialize() async {
    if (!useEmulators) {
      await Firebase.initializeApp();
      return;
    }
    if (kReleaseMode) {
      throw StateError(
        'Firebase Emulator hanya tersedia pada build pengembangan.',
      );
    }
    await Firebase.initializeApp(demoProjectId: projectId);
    await auth.useAuthEmulator(emulatorHost, 9099, automaticHostMapping: false);
    // Avoid cached data from a previous local emulator session.
    firestore.settings = const Settings(persistenceEnabled: false);
    firestore.useFirestoreEmulator(
      emulatorHost,
      8080,
      automaticHostMapping: false,
    );
  }
}
