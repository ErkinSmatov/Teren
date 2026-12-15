import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSlidingSegmentedControl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../observers/data/observer_providers.dart';
import '../../observers/domain/observers.dart';
import '../../observers/ui/widgets/observer_cards.dart';

/// «Карты»: мой код, ввод чужого кода, запросы, наблюдаемые и наблюдатели.
class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key});

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

enum _Tab { observed, observers }

class _MapsScreenState extends ConsumerState<MapsScreen> {
  static const _connectError = 'Не удалось подключиться. Попробуйте ещё раз.';

  final _code = TextEditingController();
  final _focus = FocusNode();
  var _tab = _Tab.observed;
  var _wrong = false;
  var _checking = false;

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  ObserverApi get _api => ref.read(observerApiProvider);

  Future<void> _redeem(String code) async {
    setState(() => _checking = true);
    try {
      final outcome = await _api.redeem(code);
      if (!mounted) return;
      final message = switch (outcome) {
        RedeemOutcome.active => null,
        RedeemOutcome.pending =>
          'Запрос отправлен. Данные появятся после подтверждения.',
        RedeemOutcome.notFound =>
          'Код не найден. Проверьте и попробуйте снова.',
        RedeemOutcome.self => 'Это ваш код — наблюдать за собой нельзя.',
        RedeemOutcome.rejected => 'Запрос не принят.',
      };
      final ok =
          outcome == RedeemOutcome.active || outcome == RedeemOutcome.pending;
      setState(() {
        _wrong = !ok;
        if (ok) _tab = _Tab.observed;
      });
      _code.clear();
      if (ok) _focus.unfocus();
      if (message != null) showToast(context, message, error: !ok);
    } catch (_) {
      if (!mounted) return;
      setState(() => _wrong = true);
      _code.clear();
      showToast(context, _connectError, error: true);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) showToast(context, _connectError, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final requests = ref.watch(incomingRequestsProvider).value ?? const [];

    final cell = PinTheme(
      width: 56,
      height: 60,
      textStyle: AppTheme.numeric(size: 24),
      decoration: BoxDecoration(
        color: c.base,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.foreground.withValues(alpha: 0.12)),
      ),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'Карты',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
              ),
            ),
            const ShareCodeCard(),
            const SizedBox(height: 16),
            Text(
              'Введите код, чтобы наблюдать',
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
            const SizedBox(height: 8),
            Pinput(
              controller: _code,
              focusNode: _focus,
              length: 5,
              enabled: !_checking,
              forceErrorState: _wrong,
              onChanged: (_) {
                if (_wrong) setState(() => _wrong = false);
              },
              onCompleted: _redeem,
              onTapOutside: (_) => _focus.unfocus(),
              defaultPinTheme: cell,
              focusedPinTheme: cell.copyBorderWith(
                border: Border.all(color: c.foreground, width: 1.5),
              ),
              errorPinTheme: cell.copyBorderWith(
                border: Border.all(color: c.destructive, width: 1.5),
              ),
            ),
            if (requests.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Запросы на наблюдение',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              for (final r in requests)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: RequestCard(request: r),
                ),
            ],
            const SizedBox(height: 16),
            Center(
              child: CupertinoSlidingSegmentedControl<_Tab>(
                groupValue: _tab,
                onValueChanged: (t) => setState(() => _tab = t ?? _tab),
                children: const {
                  _Tab.observed: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text('Наблюдаемые'),
                  ),
                  _Tab.observers: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text('Наблюдатели'),
                  ),
                },
              ),
            ),
            const SizedBox(height: 16),
            if (_tab == _Tab.observed) ..._observed() else ..._observers(),
          ],
        ),
      ),
    );
  }

  List<Widget> _observed() {
    final items = ref.watch(observedProvider).value;
    if (items == null) return const [];
    if (items.isEmpty) {
      return const [
        _Empty(
          icon: LucideIcons.users,
          title: 'Вы пока никого не наблюдаете',
          hint: 'Введите код выше, чтобы увидеть данные человека за сегодня.',
        ),
      ];
    }
    return [
      for (final item in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: switch (item) {
            PendingObserved() => PendingObservedCard(
              item: item,
              onCancel: () => _run(() => _api.cancel(item.linkId)),
            ),
            ObservedPatient() => ObservedPatientCard(
              patient: item,
              onRemove: () => _run(() => _api.revoke(item.linkId)),
            ),
          },
        ),
    ];
  }

  List<Widget> _observers() {
    final items = ref.watch(myObserversProvider).value;
    if (items == null) return const [];
    if (items.isEmpty) {
      return const [
        _Empty(
          icon: LucideIcons.user,
          title: 'Пока никто не наблюдает за вами',
          hint: 'Поделитесь кодом, чтобы дать доступ к своим данным.',
        ),
      ];
    }
    return [
      for (final o in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ObserverTile(
            observer: o,
            onRevoke: () => _run(() => _api.revoke(o.linkId)),
          ),
        ),
    ];
  }
}

/// Запрос с кнопками; сам отвечает на сервер и показывает итог.
class RequestCard extends ConsumerStatefulWidget {
  const RequestCard({super.key, required this.request});

  final ObservationRequest request;

  @override
  ConsumerState<RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<RequestCard> {
  var _busy = false;

  Future<void> _respond(bool accept) async {
    setState(() => _busy = true);
    // Карточка исчезнет из списка сразу после ответа — тост
    // показываем через контекст экрана.
    final screen = Navigator.of(context).context;
    try {
      await ref
          .read(observerApiProvider)
          .respond(widget.request.linkId, accept: accept);
      if (screen.mounted) {
        showToast(screen, accept ? 'Доступ разрешён' : 'Запрос отклонён');
      }
    } catch (_) {
      if (screen.mounted) {
        showToast(
          screen,
          'Не удалось ответить. Попробуйте ещё раз.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IncomingRequestCard(
    request: widget.request,
    busy: _busy,
    onAccept: () => _respond(true),
    onDecline: () => _respond(false),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.title, required this.hint});

  final IconData icon;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        spacing: 8,
        children: [
          Icon(icon, size: 28, color: c.mutedForeground),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: c.mutedForeground.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
