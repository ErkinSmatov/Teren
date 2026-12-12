import 'dart:convert';

import 'package:dartvex/dartvex.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../env/env.dart';
import 'convex_auth_provider.dart';

/// Токены хранятся в Keychain (iOS) / Keystore (Android).
class SecureTokenStore implements AuthTokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'convex_auth_tokens';
  final FlutterSecureStorage _storage;

  @override
  Future<ConvexAuthTokens?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    return ConvexAuthTokens.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> write(ConvexAuthTokens? tokens) => tokens == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: jsonEncode(tokens.toJson()));
}

/// Адаптер входа. Нужен экранам входа: `prepareSignIn(...)` перед `login()`.
final convexAuthProvider = Provider<ConvexAuthV1Provider>((ref) {
  assert(Env.convexUrl.isNotEmpty, 'Не задан --dart-define=CONVEX_URL');
  return ConvexAuthV1Provider(
    deploymentUrl: Env.convexUrl,
    store: SecureTokenStore(),
  );
});

/// Единственный клиент Convex на всё приложение (аналог ConvexReactClient).
final convexClientProvider = Provider<ConvexClientWithAuth<ConvexAuthTokens>>((
  ref,
) {
  final client = ConvexClient(
    Env.convexUrl,
  ).withAuth(ref.watch(convexAuthProvider), disposeClient: true);
  ref.onDispose(client.dispose);
  return client;
});

/// Состояние входа: загрузка / вошёл / не вошёл.
/// Стрим сразу отдаёт текущее состояние, затем все изменения.
final authStateProvider = StreamProvider<AuthState<ConvexAuthTokens>>((
  ref,
) async* {
  final client = ref.watch(convexClientProvider);
  // AuthLoading важен только при запуске, пока восстанавливается сессия.
  // При входе (гость, Google, код) экран не должен прыгать на заставку,
  // поэтому дальше «загрузку» пропускаем и ждём итога.
  var settled = client.currentAuthState is! AuthLoading;
  yield client.currentAuthState;
  yield* client.authState.where((s) {
    if (s is AuthLoading) return !settled;
    settled = true;
    return true;
  });
});

/// Вошёл ли пользователь. Не меняется при обновлении токена.
final isSignedInProvider = Provider<bool>((ref) {
  return ref.watch(
    authStateProvider.select((s) => s.value is AuthAuthenticated),
  );
});

/// Идёт ли восстановление или вход.
final isAuthLoadingProvider = Provider<bool>((ref) {
  return ref.watch(
    authStateProvider.select((s) => s.value == null || s.value is AuthLoading),
  );
});

/// Восстановить сессию при запуске. Ошибка = сессии нет, это нормально.
Future<void> restoreSession(
  ConvexClientWithAuth<ConvexAuthTokens> client,
) async {
  try {
    await client.loginFromCache();
  } catch (_) {
    // Пользователь увидит онбординг.
  }
}

/// Ключ живого запроса: имя функции + аргументы.
///
/// Аргументы сравниваются по JSON, а не по ссылке: `Map` в Dart равен
/// только самому себе, и без этого каждый rebuild создавал бы новую подписку.
class ConvexQuery {
  ConvexQuery(this.name, [this.args = const {}]) : _argsKey = jsonEncode(args);

  final String name;
  final Map<String, dynamic> args;
  final String _argsKey;

  @override
  bool operator ==(Object other) =>
      other is ConvexQuery && other.name == name && other._argsKey == _argsKey;

  @override
  int get hashCode => Object.hash(name, _argsKey);
}

/// Живой запрос Convex как Riverpod-стрим (аналог `useQuery`).
/// Переподписывается при смене пользователя.
///
/// ```dart
/// final streak = ref.watch(convexQueryProvider(ConvexQuery('home/getStreak:default')));
/// ```
final convexQueryProvider = StreamProvider.autoDispose
    .family<dynamic, ConvexQuery>((ref, query) {
      ref.watch(isSignedInProvider);
      final sub = ref
          .watch(convexClientProvider)
          .subscribe(query.name, query.args);
      ref.onDispose(sub.cancel);
      return sub.stream
          // Пока идёт загрузка, Riverpod остаётся в AsyncLoading.
          .where((result) => result is! QueryLoading)
          .map(
            (result) => switch (result) {
              QuerySuccess(:final value) => value,
              QueryError(:final message) => throw ConvexException(message),
              QueryLoading() => null,
            },
          );
    });
