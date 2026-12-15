import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../profile/data/profile_providers.dart';
import '../data/health_platform.dart';
import '../data/health_sync.dart';

/// Обёртка над вкладками: синхронизирует здоровье при запуске и при
/// возврате в приложение, а один раз после онбординга предлагает
/// подключить Apple Health / Health Connect.
class HealthSyncHost extends ConsumerStatefulWidget {
  const HealthSyncHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HealthSyncHost> createState() => _HealthSyncHostState();
}

class _HealthSyncHostState extends ConsumerState<HealthSyncHost>
    with WidgetsBindingObserver {
  bool _promptChecked = false;
  Timer? _promptTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ref.read(healthSyncProvider).run());
  }

  @override
  void dispose() {
    _promptTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(healthSyncProvider).run());
    }
  }

  Future<void> _maybePrompt() async {
    if (!HealthPlatform.isSupported || await HealthPlatform.promptSeen()) {
      return;
    }
    final platform = ref.read(healthPlatformProvider);
    final availability = await platform.availability();
    if (availability == HealthAvailability.unsupported) return;
    if (await platform.isConnected()) {
      await HealthPlatform.markPromptSeen();
      return;
    }
    // Пауза, чтобы не накладываться на системный запрос уведомлений.
    _promptTimer = Timer(const Duration(milliseconds: 1500), () async {
      if (!mounted ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      await HealthPlatform.markPromptSeen();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: context.colors.background,
        showDragHandle: true,
        builder: (_) => HealthPromptSheet(
          needsInstall: availability == HealthAvailability.needsInstall,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // Предложение — только когда профиль загрузился (известна программа).
    final loaded = ref.watch(profileProvider).hasValue;
    if (loaded && !_promptChecked) {
      _promptChecked = true;
      unawaited(_maybePrompt());
    }
    return widget.child;
  }
}

class HealthPromptSheet extends ConsumerStatefulWidget {
  const HealthPromptSheet({super.key, required this.needsInstall});

  final bool needsInstall;

  @override
  ConsumerState<HealthPromptSheet> createState() => _HealthPromptSheetState();
}

class _HealthPromptSheetState extends ConsumerState<HealthPromptSheet> {
  bool _busy = false;

  Future<void> _connect() async {
    final platform = ref.read(healthPlatformProvider);
    // Тосты — на экране под шторкой: контекст шторки закроется.
    final screen = Navigator.of(context).context;
    // ref после закрытия шторки читать нельзя — берём заранее.
    final sync = ref.read(healthSyncProvider);
    if (widget.needsInstall) {
      Navigator.pop(context);
      await platform.installProvider();
      return;
    }
    setState(() => _busy = true);
    final glucose = ref.read(hasHealthBlocksProvider);
    final result = await platform.connect(glucose: glucose);
    if (!mounted) return;
    Navigator.pop(context);
    if (!screen.mounted) return;
    if (result == HealthConnectResult.granted) {
      showToast(screen, '${HealthPlatform.name} подключён.');
      await sync.run(force: true);
    } else {
      showToast(
        screen,
        'Доступ не выдан. Подключить можно в Профиль → Здоровье.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final glucose = ref.watch(hasHealthBlocksProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const Text(
              'Подключить данные здоровья?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              glucose
                  ? 'Teren покажет шаги и активность на главной и будет '
                        'подтягивать показания глюкозы из ${HealthPlatform.name}.'
                  : 'Teren покажет шаги и активность на главной.',
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
            Text(
              'Только чтение. Подключить или отключить можно '
              'в Профиль → Здоровье.',
              style: TextStyle(fontSize: 12, color: c.mutedForeground),
            ),
            const SizedBox(height: 6),
            PrimaryButton(
              label: widget.needsInstall
                  ? 'Установить Health Connect'
                  : 'Подключить',
              loading: _busy,
              onPressed: _connect,
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(foregroundColor: c.foreground),
              child: const Text('Не сейчас'),
            ),
          ],
        ),
      ),
    );
  }
}
