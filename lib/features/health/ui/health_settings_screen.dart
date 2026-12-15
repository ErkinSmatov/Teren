import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../profile/data/profile_providers.dart';
import '../data/health_platform.dart';
import '../data/health_sync.dart';

/// Профиль → Здоровье: подключение Apple Health / Health Connect.
class HealthSettingsScreen extends ConsumerStatefulWidget {
  const HealthSettingsScreen({super.key});

  @override
  ConsumerState<HealthSettingsScreen> createState() =>
      _HealthSettingsScreenState();
}

class _HealthSettingsScreenState extends ConsumerState<HealthSettingsScreen>
    with WidgetsBindingObserver {
  HealthAvailability? _availability;
  bool _connected = false;
  bool _denied = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Человек возвращается из Play Маркета или настроек.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final platform = ref.read(healthPlatformProvider);
    try {
      final availability = await platform.availability();
      final connected = await platform.isConnected();
      if (!mounted) return;
      setState(() {
        _availability = availability;
        _connected = connected;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _availability = HealthAvailability.unsupported);
      }
    }
  }

  Future<void> _connect() async {
    setState(() => _busy = true);
    final platform = ref.read(healthPlatformProvider);
    try {
      final result = await platform.connect(
        glucose: ref.read(hasHealthBlocksProvider),
      );
      if (!mounted) return;
      switch (result) {
        case HealthConnectResult.granted:
          setState(() {
            _connected = true;
            _denied = false;
          });
          await ref.read(healthSyncProvider).run(force: true);
          if (mounted) showToast(context, '${HealthPlatform.name} подключён.');
        case HealthConnectResult.denied:
          setState(() => _denied = true);
          showToast(
            context,
            'Доступ к ${HealthPlatform.name} не выдан.',
            error: true,
          );
        case HealthConnectResult.needsInstall ||
            HealthConnectResult.unsupported:
          await _refresh();
      }
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'Не удалось синхронизировать данные здоровья.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final glucose = ref.watch(hasHealthBlocksProvider);
    final name = HealthPlatform.name;
    final muted = TextStyle(fontSize: 14, color: c.mutedForeground);
    final hint = TextStyle(fontSize: 12, color: c.mutedForeground);

    final body = <Widget>[];
    switch (_availability) {
      case null:
        break;
      case HealthAvailability.unsupported:
        body.add(
          Text(
            Platform.isAndroid
                ? 'Health Connect не поддерживается на этом устройстве.'
                : 'На этом устройстве данные здоровья недоступны.',
            style: muted,
          ),
        );
      case HealthAvailability.needsInstall:
        body.addAll([
          Text(
            'Для подключения установите или обновите приложение '
            'Health Connect из Google Play.',
            style: muted,
          ),
          PrimaryButton(
            label: 'Установить Health Connect',
            onPressed: () => ref.read(healthPlatformProvider).installProvider(),
          ),
        ]);
      case HealthAvailability.available:
        body.addAll([
          SurfaceCard(
            child: Column(
              spacing: 14,
              children: [
                _Row(
                  icon: LucideIcons.activity,
                  text: 'Шаги, калории, дистанция',
                ),
                if (glucose)
                  _Row(
                    icon: LucideIcons.heartPulse,
                    text: 'Глюкоза (если есть в $name)',
                  ),
              ],
            ),
          ),
          PrimaryButton(
            label: _connected ? 'Обновить данные' : 'Подключить $name',
            loading: _busy,
            onPressed: _connect,
          ),
          if (_denied || _connected) ...[
            OutlinedButton(
              onPressed: () =>
                  ref.read(healthPlatformProvider).openPermissionSettings(),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.foreground,
                minimumSize: const Size.fromHeight(52),
              ),
              child: const Text('Открыть настройки'),
            ),
            Text(
              'Если система больше не показывает запрос, выдайте доступ '
              'вручную в $name.',
              style: hint,
              textAlign: TextAlign.center,
            ),
          ],
          if (Platform.isAndroid && _connected)
            Text(
              'Если шагов нет, включите запись активности в Google Fit, '
              'Samsung Health или другом приложении и разрешите ему доступ '
              'в Health Connect.',
              style: hint,
              textAlign: TextAlign.center,
            ),
        ]);
    }

    return AppScreen(
      title: 'Здоровье',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          ScreenTitle(
            title: name,
            description: glucose
                ? 'Подключите $name, чтобы Teren забирал шаги, активность '
                      'и данные о глюкозе.'
                : 'Подключите $name, чтобы Teren забирал шаги и активность.',
          ),
          ...body,
          const SizedBox(height: 12),
          const Text(
            'Как используются данные',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          Text(
            'Teren только читает данные: шаги, активную энергию, дистанцию'
            '${glucose ? ', глюкозу' : ''}. Данные не записываются в $name, '
            'не используются для рекламы и не передаются третьим лицам.',
            style: hint,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Icon(icon, size: 20, color: context.colors.foreground),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
    ],
  );
}
