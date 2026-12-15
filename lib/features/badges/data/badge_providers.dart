import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_providers.dart';
import '../domain/badges.dart';

final earnedBadgesProvider =
    Provider.autoDispose<AsyncValue<List<EarnedBadge>>>(
      (ref) => ref
          .watch(
            convexQueryProvider(ConvexQuery('badges/listBadges:default', {})),
          )
          .whenData(
            (v) => [
              for (final b in v as List? ?? const [])
                EarnedBadge.fromJson(b as Map),
            ],
          ),
    );

/// Достижение, которое ещё не показали. Бэкенд выдаёт его в фоне,
/// поэтому показ завязан на подписку, а не на ответ мутации.
final unseenBadgeProvider = Provider<EarnedBadge?>((ref) {
  final v = ref
      .watch(
        convexQueryProvider(ConvexQuery('badges/getUnseenBadge:default', {})),
      )
      .value;
  return v is Map ? EarnedBadge.fromJson(v) : null;
});

Future<void> markBadgeSeen(WidgetRef ref, String id) => ref
    .read(convexClientProvider)
    .mutate('badges/markBadgeSeen:default', {'badgeId': id});
