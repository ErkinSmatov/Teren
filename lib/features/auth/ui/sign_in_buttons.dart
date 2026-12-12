import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../data/auth_service.dart';

/// Кнопки входа: Apple (только на iPhone), Google и номер телефона.
///
/// [onSignedIn] вызывается после успешного входа любым способом.
/// Экран, где стоят кнопки, сам решает, что делать дальше.
class SignInButtons extends ConsumerStatefulWidget {
  const SignInButtons({super.key, this.onSignedIn, this.enabled = true});

  final Future<void> Function()? onSignedIn;
  final bool enabled;

  @override
  ConsumerState<SignInButtons> createState() => _SignInButtonsState();
}

class _SignInButtonsState extends ConsumerState<SignInButtons> {
  /// Какая кнопка сейчас крутит индикатор.
  Object? _busy;

  bool get _locked => !widget.enabled || _busy != null;

  Future<void> _run(Object key, Future<bool> Function() signIn) async {
    if (_locked) return;
    setState(() => _busy = key);
    try {
      if (await signIn()) await widget.onSignedIn?.call();
    } on AuthCancelled {
      // Закрыл окно сам — молча возвращаемся.
    } on AuthException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<bool> _oauth(OAuthProvider provider) async {
    await ref.read(authServiceProvider).signInWithOAuth(provider);
    return true;
  }

  Future<bool> _phone() async {
    final ok = await context.push<bool>(Routes.phoneSignIn);
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (Platform.isIOS)
          _SignInButton(
            label: 'Продолжить с Apple',
            icon: Icon(Icons.apple, size: 26, color: c.background),
            filled: true,
            loading: _busy == OAuthProvider.apple,
            onPressed: _locked
                ? null
                : () => _run(
                    OAuthProvider.apple,
                    () => _oauth(OAuthProvider.apple),
                  ),
          ),
        _SignInButton(
          label: 'Продолжить с Google',
          icon: SvgPicture.asset('assets/icons/google.svg', width: 22),
          filled: !Platform.isIOS,
          loading: _busy == OAuthProvider.google,
          onPressed: _locked
              ? null
              : () => _run(
                  OAuthProvider.google,
                  () => _oauth(OAuthProvider.google),
                ),
        ),
        _SignInButton(
          label: 'Войти по номеру телефона',
          icon: Icon(LucideIcons.phone, size: 22, color: c.foreground),
          loading: false,
          onPressed: _locked ? null : () => _run(#phone, _phone),
        ),
      ],
    );
  }
}

/// Кнопка входа: тёмная залитая или светлая с обводкой.
class _SignInButton extends StatelessWidget {
  const _SignInButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final Widget icon;
  final bool loading;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = filled ? c.background : c.foreground;
    final child = loading
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [icon, Text(label)],
          );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );
    const text = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
    const size = Size.fromHeight(56);

    if (filled) {
      return FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: c.foreground,
          foregroundColor: fg,
          disabledBackgroundColor: c.foreground.withValues(alpha: 0.4),
          disabledForegroundColor: fg,
          minimumSize: size,
          shape: shape,
          textStyle: text,
        ),
        onPressed: onPressed,
        child: child,
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        minimumSize: size,
        shape: shape,
        textStyle: text,
        side: BorderSide(color: c.mutedForeground.withValues(alpha: 0.35)),
      ),
      onPressed: onPressed,
      child: child,
    );
  }
}
