# Teren

Мобильное приложение Teren (iOS, Android) на Flutter. Бэкенд — Convex (общий с TerenDesk).

## Требования

- Flutter 3.38+ (`flutter --version`)
- Xcode 26+ для iOS, Android Studio для Android

## Первый запуск

1. Скопируйте `env/dev.example.json` в `env/dev.json` и впишите адрес dev-деплоймента Convex. Файл в `.gitignore`.
2. Установите зависимости и запустите:

```bash
flutter pub get
flutter run --dart-define-from-file=env/dev.json
```

Если `flutter build apk` падает с ошибкой `25.0.3`, Flutter взял Java 25 из Android Studio, а Gradle 8.14 её не поддерживает. Укажите JDK 21:

```bash
flutter config --jdk-dir=/Users/<you>/Library/Java/JavaVirtualMachines/corretto-21.0.5/Contents/Home
```

## Структура

- `lib/core/` — общее: Convex-клиент и вход, тема, навигация, окружение.
- `lib/features/<фича>/` — экраны и логика по разделам (главная, онбординг, профиль…).
- `lib/shared/widgets/` — общие виджеты.

| React / Expo | Здесь |
|---|---|
| expo-router, `app/` | `go_router`, `lib/core/router/app_router.dart` |
| `useQuery(api.x.y)` | `ref.watch(convexQueryProvider(('x/y:default', {})))` |
| `useMutation` | `ref.read(convexClientProvider).mutation('x/y:default', {...})` |
| Context / хуки | Riverpod-провайдеры |
| `StyleSheet`, палитра | `AppColors` (`context.colors`), `AppTheme` |

## Проверка связи с Convex (spike)

Входит анонимно, читает профиль, подписывается на запрос, загружает файл в storage, обновляет токен и выходит:

```bash
CONVEX_URL=https://<deployment>.convex.cloud dart run tool/spike.dart
```

Каждый запуск создаёт анонимного пользователя в деплойменте: запускать только на dev.
