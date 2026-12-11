import 'dart:async';

import 'package:dartvex/dartvex.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/ui/home_screen.dart';
import '../../features/maps/ui/maps_screen.dart';
import '../../features/onboarding/ui/onboarding_screen.dart';
import '../../features/profile/ui/profile_screen.dart';
import '../../features/tips/ui/tips_screen.dart';
import '../../shared/widgets/app_tab_shell.dart';
import '../../shared/widgets/splash_screen.dart';
import '../convex/convex_providers.dart';

/// Пути экранов. Аналог файловой структуры expo-router.
abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const maps = '/maps';
  static const tips = '/tips';
  static const profile = '/profile';
}

/// Перерисовывает маршруты, когда меняется состояние входа.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final client = ref.watch(convexClientProvider);
  final refresh = _AuthRefresh(client.authState);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    // Аналог <Stack.Protected guard={isAuthenticated}>.
    redirect: (context, state) {
      final auth = client.currentAuthState;
      final at = state.matchedLocation;
      if (auth is AuthLoading) {
        return at == Routes.splash ? null : Routes.splash;
      }
      final signedIn = auth is AuthAuthenticated;
      if (!signedIn) return at == Routes.onboarding ? null : Routes.onboarding;
      if (at == Routes.splash || at == Routes.onboarding) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: Routes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      // Нижние вкладки. Каждая ветка хранит свой стек навигации.
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppTabShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.maps, builder: (_, _) => const MapsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.tips, builder: (_, _) => const TipsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    debugLogDiagnostics: kDebugMode,
  );
});
