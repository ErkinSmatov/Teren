import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../application/onboarding_controller.dart';
import '../domain/onboarding_data.dart';
import '../../auth/ui/sign_in_buttons.dart';
import 'steps/choice_step.dart';
import 'steps/date_step.dart';
import 'steps/plan_steps.dart';
import 'steps/rate_step.dart';
import 'steps/wheel_step.dart';
import '../../../shared/widgets/primary_button.dart';

/// Онбординг: приветствие, вопросы по одному на экран, расчёт плана,
/// имя и сохранение. Вся логика — в [OnboardingController].
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    if (state.step == OnboardingStep.welcome) {
      return _Welcome(onStart: controller.next);
    }

    final (title, subtitle) = _texts(state);
    final showNext =
        state.step != OnboardingStep.creatingPlan &&
        state.step != OnboardingStep.account;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _Header(state: state, onBack: controller.back),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: ListView(
                    key: ValueKey(state.step),
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 15,
                            color: context.colors.mutedForeground,
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      _content(context, state, controller),
                      if (state.error != null &&
                          state.step != OnboardingStep.creatingPlan) ...[
                        const SizedBox(height: 16),
                        Text(
                          state.error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.colors.destructive),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (showNext)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: PrimaryButton(
                    label:
                        state.step == OnboardingStep.name &&
                            state.data.name.trim().isEmpty
                        ? 'Пропустить'
                        : 'Далее',
                    onPressed: state.canGoNext ? controller.next : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  (String, String?) _texts(OnboardingState s) => switch (s.step) {
    OnboardingStep.sex => ('Ваш пол', 'Нужен для расчёта обмена веществ'),
    OnboardingStep.birthDate => ('Дата рождения', null),
    OnboardingStep.height => ('Ваш рост', null),
    OnboardingStep.weight => ('Ваш вес', 'Можно примерно, уточните позже'),
    OnboardingStep.weeklyWorkouts => (
      'Сколько раз в неделю тренируетесь?',
      null,
    ),
    OnboardingStep.activityLevel => (
      'Насколько вы активны в обычный день?',
      'Без учёта тренировок',
    ),
    OnboardingStep.training => ('Какие тренировки?', null),
    OnboardingStep.liftingExperience => ('Опыт силовых тренировок', null),
    OnboardingStep.cardioExperience => ('Опыт кардио', null),
    OnboardingStep.goal => ('Какая у вас цель?', null),
    OnboardingStep.targetWeight => (
      'Желаемый вес',
      s.data.goal == Goal.lose
          ? 'Меньше текущего (${_kg(s.data.weightKg)} кг)'
          : 'Больше текущего (${_kg(s.data.weightKg)} кг)',
    ),
    OnboardingStep.weightChangeRate => ('С какой скоростью?', null),
    OnboardingStep.goalTrack => ('На чём сосредоточимся?', null),
    OnboardingStep.glucometerType => ('Уточните, пожалуйста', null),
    OnboardingStep.creatingPlan => ('Готовим ваш план', null),
    OnboardingStep.plan => ('Ваш план на день', null),
    OnboardingStep.name => ('Как к вам обращаться?', 'Можно пропустить'),
    OnboardingStep.account => (
      'Сохраните прогресс',
      'Аккаунт нужен, чтобы не потерять данные при смене телефона',
    ),
    OnboardingStep.welcome => ('', null),
  };

  static String _kg(double v) =>
      v.toStringAsFixed(v % 1 == 0 ? 0 : 1).replaceAll('.', ',');

  Widget _content(
    BuildContext context,
    OnboardingState s,
    OnboardingController ctl,
  ) {
    final d = s.data;
    ChoiceStep<T> choice<T>(
      List<ChoiceOption<T>> options,
      T? selected,
      OnboardingData Function(OnboardingData, T) apply,
    ) => ChoiceStep<T>(
      options: options,
      selected: selected,
      onSelect: (v) => ctl.update((x) => apply(x, v)),
    );

    return switch (s.step) {
      OnboardingStep.sex => choice(
        [for (final v in Sex.values) ChoiceOption(v, v.label)],
        d.sex,
        (x, v) => x.copyWith(sex: v),
      ),
      OnboardingStep.birthDate => _DateHolder(
        value: d.birthDate,
        onChanged: (v) => ctl.update((x) => x.copyWith(birthDate: v)),
      ),
      OnboardingStep.height => WheelStep(
        min: 120,
        max: 230,
        step: 1,
        value: d.heightCm,
        unit: 'см',
        onChanged: (v) => ctl.update((x) => x.copyWith(heightCm: v)),
      ),
      OnboardingStep.weight => WheelStep(
        min: 30,
        max: 250,
        step: 0.5,
        decimals: 1,
        value: d.weightKg,
        unit: 'кг',
        onChanged: (v) => ctl.update((x) => x.copyWith(weightKg: v)),
      ),
      OnboardingStep.weeklyWorkouts => choice(
        [
          for (final v in WeeklyWorkouts.values)
            ChoiceOption(v, v.label, v.hint),
        ],
        d.weeklyWorkouts,
        (x, v) => x.copyWith(weeklyWorkouts: v),
      ),
      OnboardingStep.activityLevel => choice(
        [
          for (final v in ActivityLevel.values)
            ChoiceOption(v, v.label, v.hint),
        ],
        d.activityLevel,
        (x, v) => x.copyWith(activityLevel: v),
      ),
      OnboardingStep.training => choice(
        [for (final v in Training.values) ChoiceOption(v, v.label)],
        d.training,
        (x, v) => x.copyWith(training: v),
      ),
      OnboardingStep.liftingExperience => choice(
        [for (final v in Experience.values) ChoiceOption(v, v.label, v.hint)],
        d.liftingExperience,
        (x, v) => x.copyWith(liftingExperience: v),
      ),
      OnboardingStep.cardioExperience => choice(
        [for (final v in Experience.values) ChoiceOption(v, v.label, v.hint)],
        d.cardioExperience,
        (x, v) => x.copyWith(cardioExperience: v),
      ),
      OnboardingStep.goal => choice(
        [for (final v in Goal.values) ChoiceOption(v, v.label)],
        d.goal,
        // Новая цель — целевой вес выбираем заново.
        (x, v) => OnboardingData(
          sex: x.sex,
          birthDate: x.birthDate,
          heightCm: x.heightCm,
          weightKg: x.weightKg,
          weeklyWorkouts: x.weeklyWorkouts,
          activityLevel: x.activityLevel,
          liftingExperience: x.liftingExperience,
          cardioExperience: x.cardioExperience,
          goal: v,
          targetWeightKg: v == Goal.lose
              ? x.weightKg - 5
              : v == Goal.gain
              ? x.weightKg + 5
              : null,
          weightChangeRate: x.weightChangeRate,
          goalTrack: x.goalTrack,
          glucometerType: x.glucometerType,
          training: x.training,
          name: x.name,
        ),
      ),
      OnboardingStep.targetWeight => WheelStep(
        min: 30,
        max: 250,
        step: 0.5,
        decimals: 1,
        value: d.targetWeightKg ?? d.weightKg,
        unit: 'кг',
        onChanged: (v) => ctl.update((x) => x.copyWith(targetWeightKg: v)),
      ),
      OnboardingStep.weightChangeRate => RateStep(
        rate: d.weightChangeRate,
        weightKg: d.weightKg,
        targetWeightKg: d.effectiveTargetWeight,
        onChanged: (v) => ctl.update((x) => x.copyWith(weightChangeRate: v)),
      ),
      OnboardingStep.goalTrack => choice(
        [for (final v in GoalTrack.values) ChoiceOption(v, v.label, v.hint)],
        d.goalTrack,
        (x, v) => x.copyWith(goalTrack: v),
      ),
      OnboardingStep.glucometerType => choice(
        [for (final v in GlucometerType.values) ChoiceOption(v, v.label)],
        d.glucometerType,
        (x, v) => x.copyWith(glucometerType: v),
      ),
      OnboardingStep.creatingPlan => CreatingPlanStep(
        error: s.error,
        onRetry: ctl.retryTargets,
      ),
      OnboardingStep.plan => PlanStep(targets: s.targets!),
      OnboardingStep.name => NameStep(
        initial: d.name,
        onChanged: (v) => ctl.update((x) => x.copyWith(name: v)),
      ),
      OnboardingStep.account => AccountStep(
        isBusy: s.isBusy,
        onFinish: ctl.finish,
      ),
      OnboardingStep.welcome => const SizedBox.shrink(),
    };
  }
}

/// Ставит дату по умолчанию (30 лет назад), чтобы «Далее» сразу работало.
class _DateHolder extends StatefulWidget {
  const _DateHolder({required this.value, required this.onChanged});

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  @override
  State<_DateHolder> createState() => _DateHolderState();
}

class _DateHolderState extends State<_DateHolder> {
  late final DateTime _initial =
      widget.value ?? DateTime(DateTime.now().year - 30, 1, 1);

  @override
  void initState() {
    super.initState();
    if (widget.value == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.onChanged(_initial),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      DateStep(value: widget.value ?? _initial, onChanged: widget.onChanged);
}

class _Header extends StatelessWidget {
  const _Header({required this.state, required this.onBack});

  final OnboardingState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: state.isBusy ? null : onBack,
            icon: const Icon(LucideIcons.chevronLeft),
            tooltip: 'Назад',
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  state.step.section,
                  style: TextStyle(fontSize: 13, color: c.mutedForeground),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: state.progress),
                    duration: const Duration(milliseconds: 300),
                    builder: (_, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 6,
                      color: c.primary,
                      backgroundColor: c.secondary.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onStart});

  final VoidCallback onStart;

  /// Шторка с кнопками входа. После входа роутер сам решит, куда дальше:
  /// на главную, если анкета уже заполнена, или к вопросам.
  void _openSignIn(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.colors.base,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Вход',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 20),
              SignInButtons(
                onSignedIn: () async {
                  if (sheet.mounted) Navigator.of(sheet).pop();
                  if (context.mounted) GoRouter.of(context).refresh();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  LucideIcons.leaf,
                  size: 32,
                  color: c.primaryForeground,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Teren',
                style: TextStyle(fontSize: 40, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Text(
                'Снимите тарелку на камеру — калории, белки, жиры и углеводы '
                'посчитаются сами. Ответьте на пару вопросов, и мы подберём '
                'цели под вас.',
                style: TextStyle(
                  fontSize: 17,
                  height: 1.4,
                  color: c.mutedForeground,
                ),
              ),
              const Spacer(flex: 2),
              PrimaryButton(label: 'Начать', onPressed: onStart),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Уже есть аккаунт?',
                    style: TextStyle(fontSize: 15, color: c.mutedForeground),
                  ),
                  TextButton(
                    onPressed: () => _openSignIn(context),
                    child: const Text('Войти'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
