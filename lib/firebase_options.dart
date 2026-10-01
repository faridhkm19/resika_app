// Konfigurasi otomatis FlutterFire CLI untuk platform Android
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions tidak dikonfigurasi untuk platform ini. '
          'Aplikasi ini hanya mendukung Android.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAZq_MGzSNT0wn8uod3cbhPDiW_Hoiu_9g',
    appId: '1:760520574929:android:a0971d0f3851e4a16e82f0',
    messagingSenderId: '760520574929',
    projectId: 'resika-app',
    storageBucket: 'resika-app.firebasestorage.app',
  );
}

