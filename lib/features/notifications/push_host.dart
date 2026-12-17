import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/convex/convex_providers.dart';
import '../../core/push/firebase_options.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/app_screen.dart';
import '../observers/data/observer_providers.dart';

/// Канал Android: такой же id сервер передаёт в сообщении.
const _channel = AndroidNotificationChannel(
  'default',
  'Напоминания',
  description: 'Напоминания о еде, весе и запросы наблюдателей',
  importance: Importance.high,
);

/// Категория пуша о еде и её кнопки. Те же id шлёт сервер.
const foodCategoryId = 'food-reminder';
const addPhotoAction = 'add-photo';
const skipMealAction = 'skip-meal';

final _local = FlutterLocalNotificationsPlugin();

/// Пути из пуша (их шлёт сервер) в экраны приложения.
String routeForPushUrl(String? url) => switch (url) {
  '/app/(settings)/weeklyWeighIn' => Routes.weighIn,
  '/app/(tabs)/maps' => Routes.maps,
  _ => Routes.home,
};

/// Что сделать по нажатию на пуш или его кнопку.
sealed class PushTap {
  const PushTap();
}

class OpenRoute extends PushTap {
  const OpenRoute(this.route);
  final String route;
}

class SkipMeal extends PushTap {
  const SkipMeal(this.mealPoint);
  final String mealPoint;
}

PushTap pushTapFor(String? actionId, Map<String, Object?> data) {
  final mealPoint = data['mealPoint'] as String?;
  return switch (actionId) {
    addPhotoAction => const OpenRoute(Routes.camera),
    skipMealAction when mealPoint != null => SkipMeal(mealPoint),
    _ => OpenRoute(routeForPushUrl(data['url'] as String?)),
  };
}

Future<void> _initLocal({
  DidReceiveNotificationResponseCallback? onResponse,
}) async {
  await _local.initialize(
    settings: InitializationSettings(
      android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        // Кнопки пуша о еде. Обе открывают приложение: «Пропускаю»
        // отправляется на сервер уже из него, под учёткой пользователя.
        notificationCategories: [
          DarwinNotificationCategory(
            foodCategoryId,
            actions: [
              DarwinNotificationAction.plain(
                addPhotoAction,
                'Добавить фото',
                options: {DarwinNotificationActionOption.foreground},
              ),
              DarwinNotificationAction.plain(
                skipMealAction,
                'Пропускаю',
                options: {DarwinNotificationActionOption.foreground},
              ),
            ],
          ),
        ],
      ),
    ),
    onDidReceiveNotificationResponse: onResponse,
  );
  await _local
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(_channel);
}

/// Пуш с кнопками на Android приходит только данными; рисуем его сами.
/// Обычный пуш при открытом приложении Android тоже сам не показывает.
Future<void> _showOnAndroid(RemoteMessage message) async {
  if (!Platform.isAndroid) return;
  final data = message.data;
  final title = message.notification?.title ?? data['title'] as String?;
  final body = message.notification?.body ?? data['body'] as String?;
  if (title == null && body == null) return;
  final withActions = data['categoryId'] == foodCategoryId;
  await _local.show(
    id: message.messageId?.hashCode ?? message.hashCode,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        _channel.id,
        _channel.name,
        channelDescription: _channel.description,
        importance: Importance.high,
        priority: Priority.high,
        actions: withActions
            ? const [
                AndroidNotificationAction(
                  addPhotoAction,
                  'Добавить фото',
                  showsUserInterface: true,
                ),
                AndroidNotificationAction(
                  skipMealAction,
                  'Пропускаю',
                  showsUserInterface: true,
                ),
              ]
            : null,
      ),
    ),
    payload: jsonEncode({'url': data['url'], 'mealPoint': data['mealPoint']}),
  );
}

/// Пуш пришёл, пока приложение закрыто или свёрнуто (отдельный isolate).
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  // Системный показ справится сам; нам нужны только пуши-данные.
  if (message.notification != null) return;
  final options = firebaseOptions;
  if (options == null) return;
  await Firebase.initializeApp(options: options);
  await _initLocal();
  await _showOnAndroid(message);
}

/// Обёртка над вкладками: спрашивает разрешение на уведомления,
/// регистрирует токен FCM на сервере и обрабатывает нажатия на пуш.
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
      await _initLocal(onResponse: _onLocalResponse);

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
        ..add(FirebaseMessaging.onMessage.listen(_showOnAndroid))
        ..add(FirebaseMessaging.onMessageOpenedApp.listen(_onRemoteTap));

      final initial = await messaging.getInitialMessage();
      if (initial != null) _onRemoteTap(initial);

      // Android: приложение запустили кнопкой или нажатием на наш пуш.
      final launch = await _local.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && response != null) {
        _onLocalResponse(response);
      }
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

  void _onRemoteTap(RemoteMessage m) =>
      _handle(pushTapFor(m.actionIdentifier, m.data));

  void _onLocalResponse(NotificationResponse r) {
    final payload = r.payload;
    final data = payload == null
        ? const <String, Object?>{}
        : (jsonDecode(payload) as Map).cast<String, Object?>();
    _handle(pushTapFor(r.actionId, data));
  }

  Future<void> _handle(PushTap tap) async {
    if (!mounted) return;
    final router = ref.read(appRouterProvider);
    switch (tap) {
      case OpenRoute(:final route):
        router.go(Routes.home);
        if (route == Routes.camera || route == Routes.weighIn) {
          unawaited(router.push(route));
        } else if (route != Routes.home) {
          router.go(route);
        }
      case SkipMeal(:final mealPoint):
        router.go(Routes.home);
        try {
          await ref.read(convexClientProvider).mutate(
            'notifications/skipMealReminder:default',
            {'pointId': mealPoint},
          );
          final context = router.routerDelegate.navigatorKey.currentContext;
          if (context != null && context.mounted) {
            showToast(
              context,
              'Хорошо, про этот приём пищи сегодня не напомним',
            );
          }
        } catch (e) {
          debugPrint('skipMealReminder failed: $e');
        }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
