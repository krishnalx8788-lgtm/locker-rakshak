import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android: return android;
      case TargetPlatform.iOS:     return ios;
      default: throw UnsupportedError('Unsupported platform');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey:            'AIzaSyBBDcw0JHq_BDe8YoaNGsQEenDXtWrGCDA',
    databaseURL:       'https://locker-rakshak-5495c-default-rtdb.asia-southeast1.firebasedatabase.app',
    projectId:         'locker-rakshak-5495c',
    storageBucket:     'locker-rakshak-5495c.firebasestorage.app',
    messagingSenderId: '403359807611',
    appId:             '1:403359807611:android:5162a893d7c9706bdf8ade',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey:            'AIzaSyBBDcw0JHq_BDe8YoaNGsQEenDXtWrGCDA',
    appId:             '1:403359807611:android:5162a893d7c9706bdf8ade',
    messagingSenderId: '403359807611',
    projectId:         'locker-rakshak-5495c',
    databaseURL:       'https://locker-rakshak-5495c-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket:     'locker-rakshak-5495c.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey:            'AIzaSyBBDcw0JHq_BDe8YoaNGsQEenDXtWrGCDA',
    appId:             '1:403359807611:ios:5162a893d7c9706bdf8ade',
    messagingSenderId: '403359807611',
    projectId:         'locker-rakshak-5495c',
    databaseURL:       'https://locker-rakshak-5495c-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket:     'locker-rakshak-5495c.firebasestorage.app',
  );
}
