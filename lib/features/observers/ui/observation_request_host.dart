import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../maps/ui/maps_screen.dart';
import '../data/observer_providers.dart';

/// Когда приходит новый запрос на наблюдение, показывает лист с ним
/// поверх любого экрана. Когда запросов не осталось — лист закрывается.
class ObservationRequestHost extends ConsumerStatefulWidget {
  const ObservationRequestHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ObservationRequestHost> createState() =>
      _ObservationRequestHostState();
}

class _ObservationRequestHostState
    extends ConsumerState<ObservationRequestHost> {
  final _seen = <String>{};
  var _open = false;

  void _onRequests(List<String> ids) {
    if (ids.isEmpty || _open) return;
    if (ids.every(_seen.contains)) return;
    _seen.addAll(ids);
    _open = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _open = false;
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.colors.background,
        builder: (_) => const _RequestSheet(),
      );
      _open = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      incomingRequestsProvider,
      (_, next) =>
          _onRequests([for (final r in next.value ?? const []) r.linkId]),
    );
    return widget.child;
  }
}

class _RequestSheet extends ConsumerWidget {
  const _RequestSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(incomingRequestsProvider).value ?? const [];
    if (requests.isEmpty) {
      // Ответили на все — закрываемся сами.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const Text(
            'Запросы на наблюдение',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          Text(
            'Наблюдатель увидит ваши данные о питании, глюкозе и активности '
            'после подтверждения.',
            style: TextStyle(
              fontSize: 14,
              color: context.colors.mutedForeground,
            ),
          ),
          for (final r in requests) RequestCard(request: r),
        ],
      ),
    );
  }
}
