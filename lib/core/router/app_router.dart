import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/add/ui/camera_screen.dart';
import '../../features/auth/ui/confirm_phone_screen.dart';
import '../../features/auth/ui/phone_sign_in_screen.dart';
import '../../features/add/ui/favorites_screen.dart';
import '../../features/meal/ui/barcode_meal_screen.dart';
import '../../features/add/ui/describe_screen.dart';
import '../../features/home/ui/home_screen.dart';
import '../../features/meal/ui/confirm_meal_screen.dart';
import '../../features/meal/ui/meal_screen.dart';
import '../../features/maps/ui/maps_screen.dart';
import '../../features/onboarding/ui/onboarding_screen.dart';
import '../../features/profile/ui/profile_screen.dart';
import '../../features/tips/ui/tips_screen.dart';
import '../../shared/widgets/app_tab_shell.dart';
import '../../shared/widgets/splash_screen.dart';
import '../../features/profile/data/profile_providers.dart';
import '../convex/convex_providers.dart';

/// Пути экранов. Аналог файловой структуры expo-router.
abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const maps = '/maps';
  static const tips = '/tips';
  static const profile = '/profile';
  static const describe = '/add/describe';
  static const confirmMeal = '/meal/confirm';
  static const camera = '/add/camera';
  static const favorites = '/add/favorites';
  static const phoneSignIn = '/auth/phone';
  static const confirmPhone = '/auth/phone/confirm';
  static String meal(String id) => '/meal/$id';
  static String barcodeMeal(String code) => '/meal/barcode/$code';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  // Роутер создаётся один раз; при смене входа или профиля
  // только пересчитывается redirect.
  final refresh = ValueNotifier(0);
  ref.onDispose(refresh.dispose);
  void bump(_, _) => refresh.value++;
  ref.listen(isAuthLoadingProvider, bump);
  ref.listen(isSignedInProvider, bump);
  ref.listen(hasCompletedOnboardingProvider, bump);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    // Аналог <Stack.Protected> и проверки hasCompletedOnboarding.
    redirect: (context, state) {
      final at = state.matchedLocation;
      String? go(String path) => at == path ? null : path;

      // Экраны входа сами возвращают человека туда, откуда он пришёл.
      // Пока он на них, вход может смениться: не уводим его с экрана.
      if (at.startsWith('/auth/')) return null;

      if (ref.read(isAuthLoadingProvider)) return go(Routes.splash);
      if (!ref.read(isSignedInProvider)) return go(Routes.onboarding);

      final completed = ref.read(hasCompletedOnboardingProvider);
      // Вошёл, но профиль ещё грузится. На онбординге остаёмся:
      // там гость только что вошёл и сохраняет ответы.
      if (completed == null) {
        return at == Routes.onboarding ? null : go(Routes.splash);
      }
      if (!completed) return go(Routes.onboarding);
      if (at == Routes.splash || at == Routes.onboarding) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: Routes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      // Экраны поверх вкладок: панель снизу на них не видна.
      GoRoute(
        path: Routes.phoneSignIn,
        builder: (_, _) => const PhoneSignInScreen(),
      ),
      GoRoute(
        path: Routes.confirmPhone,
        builder: (_, state) =>
            ConfirmPhoneScreen(args: state.extra! as ConfirmPhoneArgs),
      ),
      GoRoute(path: Routes.describe, builder: (_, _) => const DescribeScreen()),
      GoRoute(path: Routes.camera, builder: (_, _) => const CameraScreen()),
      GoRoute(
        path: Routes.favorites,
        builder: (_, _) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/meal/barcode/:code',
        builder: (_, state) =>
            BarcodeMealScreen(barcode: state.pathParameters['code']!),
      ),
      GoRoute(
        path: Routes.confirmMeal,
        builder: (_, state) =>
            ConfirmMealScreen(source: state.extra! as ConfirmMealSource),
      ),
      GoRoute(
        path: '/meal/:id',
        builder: (_, state) => MealScreen(mealId: state.pathParameters['id']!),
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
