import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('Platform not configured.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAYx-e6vdjEz1_gm_11Neib8TpRpe4AGjE',
    appId: '1:35608943284:web:43c90b736878a491df55e1',
    messagingSenderId: '35608943284',
    projectId: 'task-manager-app-7f055',
    storageBucket: 'task-manager-app-7f055.firebasestorage.app',
    authDomain: 'task-manager-app-7f055.firebaseapp.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDwxBpwia4FevgubCIs5mW_WeXJU-uisPs',
    appId: '1:35608943284:android:87aaf3fc4c32b796df55e1',
    messagingSenderId: '35608943284',
    projectId: 'task-manager-app-7f055',
    storageBucket: 'task-manager-app-7f055.firebasestorage.app',
  );
}
