// lib/firebase_options.dart
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB5H__C3pw6_pjGv3IoBd_Fk54a3aNL7lY',
    appId: '1:8422481677:android:f38538f10f1fd365545a44',
    messagingSenderId: '8422481677',
    projectId: 'blood-donation-app-c5ab8',
    authDomain: 'YOUR_AUTH_DOMAIN',
    storageBucket: 'blood-donation-app-c5ab8.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB5H__C3pw6_pjGv3IoBd_Fk54a3aNL7lY',
    appId: '1:8422481677:android:f38538f10f1fd365545a44',
    messagingSenderId: '8422481677',
    projectId: 'blood-donation-app-c5ab8',
    storageBucket: 'blood-donation-app-c5ab8.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB5H__C3pw6_pjGv3IoBd_Fk54a3aNL7lY',
    appId: '1:8422481677:ios:0c0c0c0c0c0c0c0c0c0c0',
    messagingSenderId: '8422481677',
    projectId: 'blood-donation-app-c5ab8',
    storageBucket: 'blood-donation-app-c5ab8.firebasestorage.app',
    iosBundleId: 'com.yourcompany.blooddonation',
  );
}
