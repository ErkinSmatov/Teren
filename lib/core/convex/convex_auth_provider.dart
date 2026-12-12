import 'dart:async';
import 'dart:convert';

import 'package:dartvex/dartvex.dart';
import 'package:http/http.dart' as http;

/// Пара токенов Convex Auth: короткий JWT для запросов и refresh-токен,
/// который меняется при каждом обновлении.
class ConvexAuthTokens {
  const ConvexAuthTokens({required this.token, required this.refreshToken});

  final String token;
  final String refreshToken;

  Map<String, dynamic> toJson() => {
    'token': token,
    'refreshToken': refreshToken,
  };

  static ConvexAuthTokens fromJson(Map<String, dynamic> json) =>
      ConvexAuthTokens(
        token: json['token'] as String,
        refreshToken: json['refreshToken'] as String,
      );
}

/// Где хранить токены между запусками (в приложении — secure storage).
abstract interface class AuthTokenStore {
  Future<ConvexAuthTokens?> read();
  Future<void> write(ConvexAuthTokens? tokens);
}

/// Сессии больше нет: refresh-токен отозван или истёк.
class ConvexAuthSessionEnded extends StateError
    implements AuthSessionEndedError {
  ConvexAuthSessionEnded(super.message);
}

/// Ответ `auth:signIn`, когда провайдер требует редирект (Google, Apple).
class ConvexAuthRedirect implements Exception {
  ConvexAuthRedirect(this.redirect, this.verifier);

  final Uri redirect;
  final String verifier;
}

/// Ответ `auth:signIn`, когда код отправлен (OTP), а токенов ещё нет.
class ConvexAuthCodeSent implements Exception {
  const ConvexAuthCodeSent();
}

/// Адаптер протокола `@convex-dev/auth` 0.0.x (v1) для dartvex.
///
/// Протокол v1: всё идёт через action `auth:signIn`.
/// * вход: `{provider, params, verifier?}` → `{tokens}` | `{redirect, verifier}` | `{started}`
/// * обновление: `{refreshToken}` → `{tokens}` (refresh-токен ротируется)
/// * код из OAuth-редиректа: `{params: {code}, verifier}` → `{tokens}`
/// * выход: action `auth:signOut` с текущим JWT.
class ConvexAuthV1Provider extends AuthProvider<ConvexAuthTokens> {
  ConvexAuthV1Provider({
    required this.deploymentUrl,
    required this.store,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String deploymentUrl;
  final AuthTokenStore store;
  final http.Client _http;

  /// Аргументы следующего `login()`. Задаётся перед вызовом
  /// `ConvexClientWithAuth.login()`.
  Map<String, dynamic>? pendingSignIn;

  ConvexAuthTokens? _current;
  Future<ConvexAuthTokens>? _refreshInFlight;

  /// Вход через провайдер: `anonymous`, `telegram-otp`, `google` и т.д.
  void prepareSignIn(
    String provider, {
    Map<String, dynamic> params = const {},
    String? verifier,
  }) {
    pendingSignIn = {
      'provider': provider,
      'params': params,
      'verifier': ?verifier,
    };
  }

  /// Завершение OAuth: код из deep link + verifier из первого шага.
  void prepareOAuthCode(String code, String verifier) {
    pendingSignIn = {
      'params': {'code': code},
      'verifier': verifier,
    };
  }

  /// Первый шаг OAuth (Google, Apple): сервер отдаёт адрес страницы входа
  /// и verifier, который нужен, чтобы потом обменять код на токены.
  Future<ConvexAuthRedirect> startOAuth(
    String provider, {
    required String redirectTo,
  }) async {
    final result = await _callSignIn({
      'provider': provider,
      'params': {'redirectTo': redirectTo},
    });
    final redirect = result['redirect'];
    final verifier = result['verifier'];
    if (redirect is! String || verifier is! String) {
      throw ConvexException('Сервер не вернул адрес входа для $provider');
    }
    return ConvexAuthRedirect(Uri.parse(redirect), verifier);
  }

  /// Отправить одноразовый код (WhatsApp, Telegram). Сессия не меняется,
  /// поэтому идём мимо `login()`, чтобы не дёргать состояние входа.
  Future<void> sendCode(String provider, Map<String, dynamic> params) async {
    final result = await _callSignIn({'provider': provider, 'params': params});
    if (result['started'] != true) {
      throw ConvexException('Код не отправлен');
    }
  }

  @override
  Future<ConvexAuthTokens> login({
    required void Function(String? token) onIdToken,
  }) async {
    final args = pendingSignIn;
    pendingSignIn = null;
    if (args == null) {
      throw StateError('prepareSignIn() не вызван перед login()');
    }
    final result = await _callSignIn(args, bearer: _current?.token);
    return _acceptResult(result);
  }

  @override
  Future<ConvexAuthTokens> loginFromCache({
    required void Function(String? token) onIdToken,
  }) {
    // Параллельные обновления делят один запрос: refresh-токен одноразовый.
    return _refreshInFlight ??= _refresh().whenComplete(() {
      _refreshInFlight = null;
    });
  }

  Future<ConvexAuthTokens> _refresh() async {
    final cached = _current ?? await store.read();
    if (cached == null) {
      throw ConvexAuthSessionEnded('Нет сохранённой сессии');
    }
    final result = await _callSignIn({'refreshToken': cached.refreshToken});
    final tokens = result['tokens'];
    if (tokens == null) {
      await _save(null);
      throw ConvexAuthSessionEnded('Сессия завершена на сервере');
    }
    return _acceptResult(result);
  }

  @override
  Future<void> logout() async {
    final token = _current?.token;
    if (token != null) {
      try {
        await _post('action', 'auth:signOut', const {}, bearer: token);
      } catch (_) {
        // Уже вышли — не ошибка.
      }
    }
    await _save(null);
  }

  @override
  String extractIdToken(ConvexAuthTokens authResult) => authResult.token;

  Future<ConvexAuthTokens> _acceptResult(Map<String, dynamic> result) async {
    if (result['redirect'] != null) {
      throw ConvexAuthRedirect(
        Uri.parse(result['redirect'] as String),
        result['verifier'] as String,
      );
    }
    final tokens = result['tokens'];
    if (tokens is Map<String, dynamic>) {
      final parsed = ConvexAuthTokens.fromJson(tokens);
      await _save(parsed);
      return parsed;
    }
    if (result['started'] == true) throw const ConvexAuthCodeSent();
    throw ConvexAuthSessionEnded('Вход не выполнен');
  }

  Future<void> _save(ConvexAuthTokens? tokens) async {
    _current = tokens;
    await store.write(tokens);
  }

  Future<Map<String, dynamic>> _callSignIn(
    Map<String, dynamic> args, {
    String? bearer,
  }) async {
    final value = await _post('action', 'auth:signIn', args, bearer: bearer);
    return (value as Map).cast<String, dynamic>();
  }

  /// HTTP API Convex: POST /api/{kind}. Ошибки сети помечаем retryable,
  /// чтобы dartvex повторил обновление токена, а не разлогинил.
  Future<Object?> _post(
    String kind,
    String path,
    Map<String, dynamic> args, {
    String? bearer,
  }) async {
    final http.Response response;
    try {
      response = await _http.post(
        Uri.parse('$deploymentUrl/api/$kind'),
        headers: {
          'Content-Type': 'application/json',
          if (bearer != null) 'Authorization': 'Bearer $bearer',
        },
        body: jsonEncode({'path': path, 'args': args, 'format': 'json'}),
      );
    } on http.ClientException catch (e) {
      throw ConvexException(e.message, retryable: true);
    }
    if (response.statusCode >= 500) {
      throw ConvexException(
        'Convex $path: HTTP ${response.statusCode}',
        retryable: true,
      );
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body['status'] != 'success') {
      throw ConvexException(
        body['errorMessage'] as String? ?? 'Convex $path error',
        data: body['errorData'],
      );
    }
    return body['value'];
  }
}
