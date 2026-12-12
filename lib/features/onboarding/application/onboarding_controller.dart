import 'package:dartvex/dartvex.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_providers.dart';
import '../domain/onboarding_data.dart';

/// Шаги онбординга по порядку. [section] — подпись над прогрессом.
enum OnboardingStep {
  welcome(''),
  sex('О вас'),
  birthDate('О вас'),
  height('О вас'),
  weight('О вас'),
  weeklyWorkouts('Активность'),
  activityLevel('Активность'),
  training('Активность'),
  liftingExperience('Активность'),
  cardioExperience('Активность'),
  goal('Цель'),
  targetWeight('Цель'),
  weightChangeRate('Цель'),
  goalTrack('Цель'),
  glucometerType('Цель'),
  creatingPlan('Ваш план'),
  plan('Ваш план'),
  name('Ваш план'),
  account('Ваш план');

  const OnboardingStep(this.section);
  final String section;

  /// Шаг не показывается при таких ответах.
  bool skip(OnboardingData d) => switch (this) {
    targetWeight || weightChangeRate => d.goal == Goal.maintain,
    glucometerType => d.goalTrack != GoalTrack.glucometer,
    // Опыт спрашиваем только про те тренировки, которые человек выбрал.
    liftingExperience =>
      d.training == Training.none || d.training == Training.cardio,
    cardioExperience =>
      d.training == Training.none || d.training == Training.lifting,
    _ => false,
  };

  /// Можно ли нажать «Далее».
  bool isComplete(OnboardingData d) => switch (this) {
    sex => d.sex != null,
    birthDate => d.birthDate != null,
    weeklyWorkouts => d.weeklyWorkouts != null,
    activityLevel => d.activityLevel != null,
    training => d.training != null,
    liftingExperience => d.liftingExperience != null,
    cardioExperience => d.cardioExperience != null,
    goal => d.goal != null,
    targetWeight => d.targetWeightKg != null && _targetMatchesGoal(d),
    goalTrack => d.goalTrack != null,
    glucometerType => d.glucometerType != null,
    _ => true,
  };

  static bool _targetMatchesGoal(OnboardingData d) => switch (d.goal) {
    Goal.lose => d.targetWeightKg! < d.weightKg,
    Goal.gain => d.targetWeightKg! > d.weightKg,
    _ => true,
  };
}

class OnboardingState {
  const OnboardingState({
    this.data = const OnboardingData(),
    this.step = OnboardingStep.welcome,
    this.targets,
    this.isBusy = false,
    this.error,
  });

  final OnboardingData data;
  final OnboardingStep step;
  final NutritionTargets? targets;
  final bool isBusy;
  final String? error;

  /// Доля пройденных шагов для полосы прогресса (0..1).
  double get progress {
    final visible = OnboardingStep.values
        .where((s) => s != OnboardingStep.welcome && !s.skip(data))
        .toList();
    final i = visible.indexOf(step);
    return i < 0 ? 0 : (i + 1) / visible.length;
  }

  bool get canGoNext => !isBusy && step.isComplete(data);

  OnboardingState copyWith({
    OnboardingData? data,
    OnboardingStep? step,
    NutritionTargets? targets,
    bool? isBusy,
    String? error,
    bool clearError = false,
  }) => OnboardingState(
    data: data ?? this.data,
    step: step ?? this.step,
    targets: targets ?? this.targets,
    isBusy: isBusy ?? this.isBusy,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Логика онбординга (аналог OnboardingContext + Onboarding.tsx).
class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  void update(OnboardingData Function(OnboardingData) change) {
    state = state.copyWith(data: change(state.data), clearError: true);
  }

  void next() {
    if (!state.canGoNext) return;
    final steps = OnboardingStep.values;
    var i = state.step.index + 1;
    while (i < steps.length && steps[i].skip(state.data)) {
      i++;
    }
    if (i >= steps.length) return;
    state = state.copyWith(step: steps[i], clearError: true);
    if (steps[i] == OnboardingStep.creatingPlan) _computeTargets();
  }

  void back() {
    final steps = OnboardingStep.values;
    var i = state.step.index - 1;
    // Экран расчёта при возврате пропускаем: он сам уходит дальше.
    while (i > 0 &&
        (steps[i].skip(state.data) ||
            steps[i] == OnboardingStep.creatingPlan)) {
      i--;
    }
    if (i < 0) return;
    state = state.copyWith(step: steps[i], clearError: true);
  }

  /// Считает цели на сервере. Запрос не требует входа.
  Future<void> _computeTargets() async {
    state = state.copyWith(isBusy: true);
    try {
      // Небольшая пауза, чтобы экран расчёта не мигал.
      final results = await Future.wait([
        ref
            .read(convexClientProvider)
            .query(
              'nutrition/computeNutritionTargets:default',
              state.data.toTargetsArgs(),
            ),
        Future<void>.delayed(const Duration(milliseconds: 2500)),
      ]);
      final targets = NutritionTargets.fromJson(
        (results.first as Map).cast<String, dynamic>(),
      );
      state = state.copyWith(
        targets: targets,
        isBusy: false,
        step: OnboardingStep.plan,
      );
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        error: 'Не удалось рассчитать план. Проверьте интернет.',
      );
    }
  }

  void retryTargets() => _computeTargets();

  /// Последний шаг: сохранение профиля и имени. Если человек не вошёл
  /// через Apple, Google или телефон, сначала гостевой вход.
  /// Дальше роутер сам откроет главную.
  Future<void> finish() async {
    final targets = state.targets;
    if (targets == null || state.isBusy) return;
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final client = ref.read(convexClientProvider);
      if (client.currentAuthState is! AuthAuthenticated) {
        ref.read(convexAuthProvider).prepareSignIn('anonymous');
        await client.login();
      }
      await client.mutate('profiles/completeOnboarding:default', {
        'data': state.data.toProfileData(),
        'targets': targets.toJson(),
      });
      final name = state.data.name.trim();
      if (name.isNotEmpty) {
        // Имя не критично: при ошибке его можно задать в профиле.
        try {
          await client.mutate('users/updateUserName:default', {'name': name});
        } catch (_) {}
      }
      state = state.copyWith(isBusy: false);
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        error: 'Не удалось сохранить профиль. Попробуйте ещё раз.',
      );
    }
  }
}

final onboardingControllerProvider =
    NotifierProvider.autoDispose<OnboardingController, OnboardingState>(
      OnboardingController.new,
    );
