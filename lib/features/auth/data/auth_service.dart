import 'package:dartvex/dartvex.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

import '../../../core/convex/convex_auth_provider.dart';
import '../../../core/convex/convex_providers.dart';

/// Ошибка входа с текстом для человека.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Человек закрыл окно входа сам. Это не ошибка, тост не нужен.
class AuthCancelled implements Exception {
  const AuthCancelled();
}

enum OAuthProvider {
  google('google'),
  apple('apple');

  const OAuthProvider(this.id);
  final String id;
}

/// Куда отправить код: в WhatsApp или в Telegram.
enum OtpChannel {
  whatsapp('whatsapp-otp', 'WhatsApp', 6),
  telegram('telegram-otp', 'Telegram', 4);

  const OtpChannel(this.providerId, this.label, this.codeLength);

  final String providerId;
  final String label;

  /// WhatsApp принимает только 6 цифр, Telegram шлёт 4.
  final int codeLength;

  OtpChannel get other => this == whatsapp ? telegram : whatsapp;
}

/// Номер для проверки в App Store: вход без кода.
/// Сервер пускает по нему только через провайдер `phone-review`.
const reviewerPhone = '+77630000000';

/// Вход в аккаунт: Google, Apple, код по номеру телефона.
///
/// Как в React-версии с `useAuthActions`, только без хука:
/// методы вызываются из экранов через `ref.read(authServiceProvider)`.
class AuthService {
  AuthService(this._ref);

  final Ref _ref;

  /// Схема приложения. На неё сервер вернёт человека после входа.
  /// Должна совпадать с SITE_URL на бэкенде (`terenai:///`).
  static const _scheme = 'terenai';
  static const _redirectTo = '$_scheme://';

  ConvexAuthV1Provider get _auth => _ref.read(convexAuthProvider);
  ConvexClientWithAuth<ConvexAuthTokens> get _client =>
      _ref.read(convexClientProvider);

  /// Google или Apple через системное окно браузера.
  ///
  /// 1. Сервер отдаёт адрес страницы входа.
  /// 2. Открываем её; после входа браузер уходит на `terenai://?code=…`.
  /// 3. Меняем код на токены.
  Future<void> signInWithOAuth(OAuthProvider provider) async {
    final ConvexAuthRedirect start;
    try {
      start = await _auth.startOAuth(provider.id, redirectTo: _redirectTo);
    } catch (_) {
      throw const AuthException('Не удалось начать вход. Проверьте интернет');
    }

    final String callback;
    try {
      callback = await FlutterWebAuth2.authenticate(
        url: start.redirect.toString(),
        callbackUrlScheme: _scheme,
      );
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') throw const AuthCancelled();
      throw const AuthException('Не удалось войти. Попробуйте ещё раз');
    }

    final code = Uri.parse(callback).queryParameters['code'];
    if (code == null || code.isEmpty) {
      throw const AuthException('Не удалось войти. Попробуйте ещё раз');
    }
    await _login(() => _auth.prepareOAuthCode(code, start.verifier));
  }

  /// Отправить код на номер. [phone] — в формате E.164.
  Future<void> sendPhoneCode(OtpChannel channel, String phone) async {
    try {
      await _auth.sendCode(channel.providerId, {'phone': phone});
    } on ConvexException catch (e) {
      throw AuthException(_otpErrorText(e.data, channel));
    } catch (_) {
      throw AuthException(_otpErrorText(null, channel));
    }
  }

  /// Проверить код. При ошибке человек увидит, что код неверный.
  Future<void> verifyPhoneCode(OtpChannel channel, String phone, String code) {
    return _login(
      () => _auth.prepareSignIn(
        channel.providerId,
        params: {'phone': phone, 'code': code},
      ),
      failure: 'Неверный код',
    );
  }

  /// Вход ревьюера App Store по [reviewerPhone] без кода.
  Future<void> signInReviewer() {
    return _login(
      () =>
          _auth.prepareSignIn('phone-review', params: {'phone': reviewerPhone}),
    );
  }

  Future<void> _login(
    void Function() prepare, {
    String failure = 'Не удалось войти. Попробуйте ещё раз',
  }) async {
    prepare();
    try {
      await _client.login();
    } catch (_) {
      throw AuthException(failure);
    }
  }

  /// Текст ошибки отправки кода. Сервер присылает `{code, channel}`.
  static String _otpErrorText(Object? data, OtpChannel channel) {
    final code = data is Map ? data['code'] : null;
    final name = channel.label;
    final other = channel.other.label;
    return switch (code) {
      'CHANNEL_UNREACHABLE' =>
        'Не удалось отправить код в $name. Попробуйте $other',
      'RATE_LIMITED' => 'Слишком много запросов кода. Попробуйте позже',
      'INVALID_PHONE' => 'Проверьте номер телефона',
      _ => 'Не удалось отправить код в $name. Попробуйте $other или позже',
    };
  }
}

final authServiceProvider = Provider<AuthService>(AuthService.new);
