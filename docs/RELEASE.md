# Выпуск сборки

Версия берётся из `pubspec.yaml` (`version: 2.0.0+3`, где после `+` номер сборки).
Каждой новой загрузке в TestFlight или Google Play нужен номер больше прежнего.

## Настройки окружения

```bash
cp env/prod.example.json env/prod.json   # и заполнить
```

Сейчас `env/prod.json` указывает на тот же Convex, что и живое приложение (`keen-meerkat-110`).

## iOS (TestFlight)

```bash
flutter build ipa --release --dart-define-from-file=env/prod.json
```

Если экспорт IPA падает с «No signing certificate», загрузите архив
`build/ios/archive/Runner.xcarchive` через Xcode: Window → Organizer → Distribute App.

## Android (Google Play)

1. Положите ключ загрузки (upload key) в `android/upload-keystore.jks`.
   Если приложение уже в Play и ключ создавал EAS, скачайте его: `eas credentials` → Android → Keystore.
2. Скопируйте `android/key.properties.example` в `android/key.properties` и заполните пароли.
3. Соберите:

```bash
flutter build appbundle --release --dart-define-from-file=env/prod.json
```

Файл для Play Console: `build/app/outputs/bundle/release/app-release.aab`.
Номер сборки должен быть больше последнего в Play Console; при необходимости задайте его так:
`--build-number=<число>`.

## Иконка и заставка

```bash
./tool/make_icons.sh
dart run flutter_native_splash:create
```
