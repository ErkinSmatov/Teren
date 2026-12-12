import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/auth_service.dart';
import '../domain/phone_country.dart';
import 'confirm_phone_screen.dart';

/// Вход по номеру: страна, номер и куда прислать код.
/// Закрывается с `true`, когда вход прошёл.
class PhoneSignInScreen extends ConsumerStatefulWidget {
  const PhoneSignInScreen({super.key});

  @override
  ConsumerState<PhoneSignInScreen> createState() => _PhoneSignInScreenState();
}

class _PhoneSignInScreenState extends ConsumerState<PhoneSignInScreen> {
  final _field = TextEditingController();
  PhoneCountry _country = phoneCountries.first;
  String _digits = '';
  OtpChannel? _sending;

  bool get _complete => _country.isComplete(_digits);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _onChanged(String raw) {
    final next = _country.digitsFrom(raw);
    // Номер уже полный, а человек допечатал цифру: оставляем как было.
    final typedExtra =
        _complete && next.length == _digits.length && !raw.startsWith('+');
    setState(() => _digits = typedExtra ? _digits : next);
    final text = _country.format(_digits);
    _field.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<PhoneCountry>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.colors.base,
      builder: (_) => _CountryList(selected: _country),
    );
    if (picked == null || picked == _country) return;
    setState(() {
      _country = picked;
      _digits = '';
      _field.clear();
    });
  }

  Future<void> _send(OtpChannel channel) async {
    if (!_complete || _sending != null) return;
    final phone = _country.e164(_digits);
    final auth = ref.read(authServiceProvider);
    setState(() => _sending = channel);
    try {
      if (phone == reviewerPhone) {
        await auth.signInReviewer();
        if (mounted) context.pop(true);
        return;
      }
      await auth.sendPhoneCode(channel, phone);
      if (!mounted) return;
      final ok = await context.push<bool>(
        Routes.confirmPhone,
        extra: ConfirmPhoneArgs(channel: channel, phone: phone),
      );
      if (ok == true && mounted) context.pop(true);
    } on AuthException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScreen(
      title: 'Вход',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenTitle(
            title: 'Вход по номеру телефона',
            description: 'Пришлём код подтверждения в WhatsApp или Telegram',
          ),
          Container(
            decoration: BoxDecoration(
              color: c.base,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: _pickCountry,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 10, 18),
                    child: Row(
                      spacing: 6,
                      children: [
                        Text(
                          _country.flag,
                          style: const TextStyle(fontSize: 22),
                        ),
                        Text(
                          '+${_country.dialCode}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Icon(
                          LucideIcons.chevronDown,
                          size: 18,
                          color: c.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, height: 28, color: c.muted),
                Expanded(
                  child: TextField(
                    controller: _field,
                    autofocus: true,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d+ ]')),
                    ],
                    onChanged: _onChanged,
                    style: const TextStyle(fontSize: 18, letterSpacing: 0.5),
                    decoration: InputDecoration(
                      hintText: _country.format('0' * _country.length),
                      hintStyle: TextStyle(color: c.mutedForeground),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          PrimaryButton(
            label: 'Код в WhatsApp',
            loading: _sending == OtpChannel.whatsapp,
            onPressed: _complete && _sending == null
                ? () => _send(OtpChannel.whatsapp)
                : null,
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: c.foreground,
              minimumSize: const Size.fromHeight(56),
              textStyle: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(
                color: c.mutedForeground.withValues(alpha: 0.35),
              ),
            ),
            onPressed: _complete && _sending == null
                ? () => _send(OtpChannel.telegram)
                : null,
            child: _sending == OtpChannel.telegram
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text('Код в Telegram'),
          ),
        ],
      ),
    );
  }
}

class _CountryList extends StatelessWidget {
  const _CountryList({required this.selected});

  final PhoneCountry selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final country in phoneCountries)
            ListTile(
              leading: Text(country.flag, style: const TextStyle(fontSize: 24)),
              title: Text(country.name, style: const TextStyle(fontSize: 16)),
              subtitle: Text(
                '+${country.dialCode}',
                style: TextStyle(color: c.mutedForeground),
              ),
              trailing: country == selected
                  ? Icon(LucideIcons.check, color: c.foreground)
                  : null,
              onTap: () => Navigator.of(context).pop(country),
            ),
        ],
      ),
    );
  }
}
