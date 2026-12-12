import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../data/auth_service.dart';

class ConfirmPhoneArgs {
  const ConfirmPhoneArgs({required this.channel, required this.phone});

  final OtpChannel channel;

  /// Номер в формате E.164.
  final String phone;
}

/// Ввод кода из WhatsApp или Telegram. Закрывается с `true` после входа.
class ConfirmPhoneScreen extends ConsumerStatefulWidget {
  const ConfirmPhoneScreen({super.key, required this.args});

  final ConfirmPhoneArgs args;

  @override
  ConsumerState<ConfirmPhoneScreen> createState() => _ConfirmPhoneScreenState();
}

class _ConfirmPhoneScreenState extends ConsumerState<ConfirmPhoneScreen> {
  static const _resendDelay = 59;

  final _code = TextEditingController();
  bool _checking = false;
  bool _wrong = false;
  int _resendIn = _resendDelay;
  Timer? _timer;

  OtpChannel get _channel => widget.args.channel;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendIn = _resendDelay);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendIn <= 1) t.cancel();
      setState(() => _resendIn--);
    });
  }

  Future<void> _verify(String code) async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _wrong = false;
    });
    try {
      await ref
          .read(authServiceProvider)
          .verifyPhoneCode(_channel, widget.args.phone, code);
      if (mounted) context.pop(true);
    } on AuthException {
      if (!mounted) return;
      setState(() => _wrong = true);
      _code.clear();
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    if (_resendIn > 0) return;
    try {
      await ref
          .read(authServiceProvider)
          .sendPhoneCode(_channel, widget.args.phone);
      if (!mounted) return;
      _startCountdown();
      showToast(context, 'Код отправлен ещё раз');
    } on AuthException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cell = PinTheme(
      width: _channel.codeLength > 4 ? 50 : 64,
      height: 64,
      textStyle: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
      decoration: BoxDecoration(
        color: c.base,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.transparent, width: 1.5),
      ),
    );

    return AppScreen(
      title: 'Вход',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenTitle(
            title: 'Введите код',
            description:
                'Отправили код в ${_channel.label} на номер '
                '${widget.args.phone}',
          ),
          Center(
            child: Pinput(
              controller: _code,
              length: _channel.codeLength,
              autofocus: true,
              enabled: !_checking,
              forceErrorState: _wrong,
              errorText: _wrong ? 'Неверный код. Попробуйте ещё раз' : null,
              errorTextStyle: TextStyle(color: c.destructive, fontSize: 14),
              onChanged: (_) {
                if (_wrong) setState(() => _wrong = false);
              },
              onCompleted: _verify,
              defaultPinTheme: cell,
              focusedPinTheme: cell.copyBorderWith(
                border: Border.all(color: c.foreground, width: 1.5),
              ),
              errorPinTheme: cell.copyBorderWith(
                border: Border.all(color: c.destructive, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 28),
          if (_checking)
            const Center(child: CircularProgressIndicator())
          else
            Center(
              child: TextButton(
                onPressed: _resendIn > 0 ? null : _resend,
                child: Text(
                  _resendIn > 0
                      ? 'Отправить снова через $_resendIn с'
                      : 'Отправить код снова',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
