import 'package:auto_garage_201/core/config/firebase_backend.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android emulator reaches the host through 10.0.2.2', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(FirebaseBackend.emulatorHost, '10.0.2.2');
  });

  test('desktop uses loopback and local project is isolated', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(FirebaseBackend.emulatorHost, '127.0.0.1');
    expect(FirebaseBackend.projectId.startsWith('demo-'), isTrue);
  });
}
