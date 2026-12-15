import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/convex/convex_providers.dart';
import '../../core/router/app_router.dart';
import '../observers/data/observer_providers.dart';

/// Канал Android: такой же id сервер передаёт в сообщении.
const _channel = AndroidNotificationChannel(
  'default',
  'Напоминания',
  description: 'Напоминания о еде, весе и запросы наблюдателей',
  importance: Importance.high,
);

final _local = FlutterLocalNotificationsPlugin();

/// Пути из пуша (их шлёт сервер) в экраны приложения.
String routeForPushUrl(String? url) => switch (url) {
  '/app/(settings)/weeklyWeighIn' => Routes.weighIn,
  '/app/(tabs)/maps' => Routes.maps,
  _ => Routes.home,
};

/// Обёртка над вкладками: спрашивает разрешение на уведомления,
/// регистрирует токен FCM на сервере и открывает нужный экран по нажатию
/// на пуш.
class PushHost extends ConsumerStatefulWidget {
  const PushHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushHost> createState() => _PushHostState();
}

class _PushHostState extends ConsumerState<PushHost> {
  final _subs = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    unawaited(_setUp());
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  Future<void> _setUp() async {
    // Firebase не настроен (например, на десктопе) — пушей нет.
    if (Firebase.apps.isEmpty) return;
    final messaging = FirebaseMessaging.instance;
    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (r) => _open(r.payload),
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);

      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      // iOS показывает пуш и при открытом приложении.
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        sound: true,
      );

      // Сервер шлёт по токену FCM (HTTP v1, поле token). Новый способ
      // через Installation ID выключен по умолчанию и сервером не используется.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await _record(token);
      _subs
        // ignore: deprecated_member_use
        ..add(messaging.onTokenRefresh.listen(_record))
        ..add(FirebaseMessaging.onMessage.listen(_showInForeground))
        ..add(
          FirebaseMessaging.onMessageOpenedApp.listen(
            (m) => _open(m.data['url'] as String?),
          ),
        );

      final initial = await messaging.getInitialMessage();
      if (initial != null) _open(initial.data['url'] as String?);
    } catch (e) {
      // Пуши не обязательны для работы приложения.
      debugPrint('push setup failed: $e');
    }
  }

  Future<void> _record(String token) async {
    if (!ref.read(isSignedInProvider)) return;
    try {
      await ref
          .read(convexClientProvider)
          .mutate('notifications/recordPushToken:default', {
            'expoPushToken': token,
            'platform': Platform.isIOS ? 'ios' : 'android',
            'timezoneOffsetMinutes': jsTimezoneOffset(),
          });
    } catch (e) {
      debugPrint('recordPushToken failed: $e');
    }
  }

  /// Android сам не показывает пуш, пока приложение открыто.
  Future<void> _showInForeground(RemoteMessage message) async {
    final n = message.notification;
    if (n == null || !Platform.isAndroid) return;
    await _local.show(
      id: message.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: message.data['url'] as String?,
    );
  }

  void _open(String? url) {
    if (!mounted) return;
    ref.read(appRouterProvider).go(routeForPushUrl(url));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
