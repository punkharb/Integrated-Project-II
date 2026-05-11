// Stub generated before `flutterfire configure`. Will be overwritten in Phase B.
// Do not hand-edit — regenerate via: flutterfire configure --project=<id>

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions stub: unsupported platform. Run `flutterfire configure`.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAAHulHTLmClHro2sm6uPPUIANhxBPELKg',
    appId: '1:446106940478:web:aeb80c415bf189fbbbcd6f',
    messagingSenderId: '446106940478',
    projectId: 'integrated-project-ii-group-iv',
    authDomain: 'integrated-project-ii-group-iv.firebaseapp.com',
    storageBucket: 'integrated-project-ii-group-iv.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBpOaUzVAAlNCB9tqzZGa5gkCu_0TgGQpA',
    appId: '1:446106940478:android:6d18e709e1db2cdebbcd6f',
    messagingSenderId: '446106940478',
    projectId: 'integrated-project-ii-group-iv',
    storageBucket: 'integrated-project-ii-group-iv.firebasestorage.app',
  );
}
