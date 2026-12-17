import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/convex/convex_providers.dart';
import 'core/env/env.dart';
import 'core/push/firebase_options.dart';
import 'features/notifications/push_host.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase нужен только для пушей: ошибка не мешает запуску.
  final options = firebaseOptions;
  if (options != null) {
    try {
      await Firebase.initializeApp(options: options);
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
    } catch (e) {
      debugPrint('Firebase init failed: $e');
    }
  }

  // Контейнер Riverpod создаём заранее, чтобы восстановить сессию до UI.
  final container = ProviderContainer();
  final client = container.read(convexClientProvider);
  // Пока сессия восстанавливается, виден нативный сплэш. Без сети не ждём
  // дольше 5 секунд: dartvex продолжит попытки в фоне.
  await restoreSession(
    client,
  ).timeout(const Duration(seconds: 5), onTimeout: () {});

  Widget app = UncontrolledProviderScope(
    container: container,
    child: const TerenApp(),
  );

  if (Env.sentryDsn.isEmpty) {
    runApp(app);
    return;
  }
  await SentryFlutter.init((options) {
    options.dsn = Env.sentryDsn;
    options.environment = Env.sentryEnvironment;
    options.tracesSampleRate = 0.2;
  }, appRunner: () => runApp(SentryWidget(child: app)));
}
