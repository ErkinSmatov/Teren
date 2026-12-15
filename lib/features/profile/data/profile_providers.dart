import 'package:dartvex/dartvex.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_providers.dart';

/// Профиль текущего пользователя (`profiles/getProfile`), живой.
/// null — профиля нет или пользователь не вошёл.
final profileProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final client = ref.watch(convexClientProvider);
  // Переподписываемся, когда меняется пользователь.
  final signedIn = ref.watch(isSignedInProvider);
  if (!signedIn) return Stream.value(null);

  final sub = client.subscribe('profiles/getProfile:default');
  ref.onDispose(sub.cancel);
  return sub.stream
      .where((r) => r is! QueryLoading)
      .map(
        (r) => switch (r) {
          QuerySuccess(:final value) =>
            value == null ? null : (value as Map).cast<String, dynamic>(),
          QueryError(:final message) => throw ConvexException(message),
          QueryLoading() => null,
        },
      );
});

/// Онбординг пройден? null — ещё загружается.
final hasCompletedOnboardingProvider = Provider<bool?>((ref) {
  final profile = ref.watch(profileProvider);
  return switch (profile) {
    AsyncData(:final value) => value?['hasCompletedOnboarding'] == true,
    AsyncError() => false,
    _ => null,
  };
});

/// Показывать блоки сахара и давления: программа «Диабет» (glucometer)
/// или «Биохакинг».
final hasHealthBlocksProvider = Provider<bool>((ref) {
  final data = ref.watch(profileProvider).value?['data'];
  final track = data is Map ? data['goalTrack'] : null;
  return track == 'glucometer' || track == 'biohacking';
});
