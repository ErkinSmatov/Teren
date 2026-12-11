# Teren

Мобильное приложение Teren (iOS, Android) на Flutter. Бэкенд — Convex (общий с TerenDesk).

## Требования

- Flutter 3.38+ (`flutter --version`)
- Xcode 26+ для iOS, Android Studio для Android

## Первый запуск

```bash
flutter pub get
flutter run --dart-define=CONVEX_URL=https://<deployment>.convex.cloud
```

## Проверка связи с Convex (spike)

Входит анонимно, читает профиль, подписывается на запрос, загружает файл в storage, обновляет токен и выходит:

```bash
CONVEX_URL=https://<deployment>.convex.cloud dart run tool/spike.dart
```

Каждый запуск создаёт анонимного пользователя в деплойменте: запускать только на dev.
