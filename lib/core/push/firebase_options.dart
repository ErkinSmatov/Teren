import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Настройки Firebase проекта terenai. Это публичные идентификаторы
/// приложения (они и так есть внутри сборки), не секреты.
/// Нужны только для пушей (FCM).
FirebaseOptions? get firebaseOptions => switch (defaultTargetPlatform) {
  TargetPlatform.iOS => const FirebaseOptions(
    apiKey: 'AIzaSyC39x4OIhHG7lBT2qFh85GR-Blp5DixyxQ',
    appId: '1:1014689728104:ios:9e43333c50e42d1ca75ddd',
    messagingSenderId: '1014689728104',
    projectId: 'terenai',
    storageBucket: 'terenai.firebasestorage.app',
    iosBundleId: 'com.codetau.terenai',
  ),
  TargetPlatform.android => const FirebaseOptions(
    apiKey: 'AIzaSyBNYaPNujUZNErECoUiGJPRj59uG5W82tc',
    appId: '1:1014689728104:android:5dba5e819daa7d80a75ddd',
    messagingSenderId: '1014689728104',
    projectId: 'terenai',
    storageBucket: 'terenai.firebasestorage.app',
  ),
  _ => null,
};
