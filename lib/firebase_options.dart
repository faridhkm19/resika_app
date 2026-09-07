// File yang di-generate otomatis oleh FlutterFire CLI.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

// Konfigurasi Firebase untuk setiap platform yang didukung.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBEgXwEqX7eQPmvTYYQmso1lA5K2xL9VOI',
    appId: '1:760520574929:web:db61508bf8283a6f6e82f0',
    messagingSenderId: '760520574929',
    projectId: 'resika-app',
    authDomain: 'resika-app.firebaseapp.com',
    storageBucket: 'resika-app.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAZq_MGzSNT0wn8uod3cbhPDiW_Hoiu_9g',
    appId: '1:760520574929:android:a0971d0f3851e4a16e82f0',
    messagingSenderId: '760520574929',
    projectId: 'resika-app',
    storageBucket: 'resika-app.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBBkWuNN4GoAzAG2o59KSHjSjP2uWb_vFs',
    appId: '1:760520574929:ios:6a20809e1145395a6e82f0',
    messagingSenderId: '760520574929',
    projectId: 'resika-app',
    storageBucket: 'resika-app.firebasestorage.app',
    iosBundleId: 'com.example.resikaApp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBBkWuNN4GoAzAG2o59KSHjSjP2uWb_vFs',
    appId: '1:760520574929:ios:6a20809e1145395a6e82f0',
    messagingSenderId: '760520574929',
    projectId: 'resika-app',
    storageBucket: 'resika-app.firebasestorage.app',
    iosBundleId: 'com.example.resikaApp',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBEgXwEqX7eQPmvTYYQmso1lA5K2xL9VOI',
    appId: '1:760520574929:web:c22759fec35c9f996e82f0',
    messagingSenderId: '760520574929',
    projectId: 'resika-app',
    authDomain: 'resika-app.firebaseapp.com',
    storageBucket: 'resika-app.firebasestorage.app',
  );
}
