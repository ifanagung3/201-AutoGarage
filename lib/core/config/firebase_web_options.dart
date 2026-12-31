import 'package:firebase_core/firebase_core.dart';

/// Konfigurasi aplikasi Web "201 AutoGarage Admin Web". Android dan iOS
/// memakai google-services.json / GoogleService-Info.plist.
///
/// apiKey di sini adalah pengenal publik yang memang ikut terkirim ke browser;
/// yang menjaga data adalah firestore.rules.
const firebaseWebOptions = FirebaseOptions(
  apiKey: 'AIzaSyAz1tY_v6CeiHALBop7GlTsXTdAPjOevzs',
  appId: '1:118081248695:web:3c6889a63ee02454311c32',
  messagingSenderId: '118081248695',
  projectId: 'autogarage-201',
  authDomain: 'autogarage-201.firebaseapp.com',
  storageBucket: 'autogarage-201.firebasestorage.app',
);
