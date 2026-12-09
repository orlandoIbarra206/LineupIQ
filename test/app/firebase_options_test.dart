import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineupiq/firebase_options.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('cada plataforma usa su app de Firebase, del mismo proyecto', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final android = opcionesDeFirebase;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final ios = opcionesDeFirebase;

    expect(android.appId, contains(':android:'));
    expect(ios.appId, contains(':ios:'));
    expect(ios.iosBundleId, 'com.example.lineupiq');
    expect(ios.projectId, android.projectId);
    expect(ios.messagingSenderId, android.messagingSenderId);
  });
}
