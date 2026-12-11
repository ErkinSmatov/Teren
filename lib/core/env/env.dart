/// Настройки окружения. Передаются при сборке:
/// `flutter run --dart-define=CONVEX_URL=... --dart-define=SENTRY_DSN=...`
/// или одним файлом: `--dart-define-from-file=env/dev.json`.
abstract final class Env {
  static const convexUrl = String.fromEnvironment('CONVEX_URL');
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');
  static const sentryEnvironment = String.fromEnvironment(
    'SENTRY_ENVIRONMENT',
    defaultValue: 'development',
  );
}
