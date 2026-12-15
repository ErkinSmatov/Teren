import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/format/ru_date.dart';
import '../../../../shared/widgets/app_screen.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/glow_card.dart';
import '../../../../shared/widgets/warning_badge.dart';
import '../../../health/domain/glucose.dart';
import '../../../home/ui/widgets/calorie_card.dart';
import '../../data/observer_providers.dart';
import '../../domain/observers.dart';

const _glowDark = Color(0xFF73887B);
const _glowLight = Color(0x3873887B);
const _alertDark = Color(0xFFB84244);
const _alertLight = Color(0x47B84244);

/// Карточка наблюдателей со спокойным свечением.
class ObserverCardShell extends StatelessWidget {
  const ObserverCardShell({super.key, required this.child, this.alert = false});

  final Widget child;
  final bool alert;

  @override
  Widget build(BuildContext context) => GlowCard(
    darkGlow: alert ? _alertDark : _glowDark,
    lightGlow: alert ? _alertLight : _glowLight,
    radius: 28,
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

/// Круглый аватар с первой буквой имени.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: c.primaryForeground,
        ),
        child: IconTheme.merge(
          data: IconThemeData(color: c.primaryForeground, size: 24),
          child: child,
        ),
      ),
    );
  }
}

String _initial(String name) =>
    name.isEmpty ? '?' : name.characters.first.toUpperCase();

/// Мой постоянный код: показать, обновить, отправить.
class ShareCodeCard extends ConsumerStatefulWidget {
  const ShareCodeCard({super.key});

  @override
  ConsumerState<ShareCodeCard> createState() => _ShareCodeCardState();
}

class _ShareCodeCardState extends ConsumerState<ShareCodeCard> {
  static const _connectError = 'Не удалось подключиться. Попробуйте ещё раз.';
  String? _code;

  @override
  void initState() {
    super.initState();
    ref
        .read(observerApiProvider)
        .code()
        .then((v) {
          if (mounted) setState(() => _code = v);
        })
        .catchError((_) {
          if (mounted) showToast(context, _connectError, error: true);
        });
  }

  Future<void> _regenerate() async {
    final ok = await confirmAction(
      context,
      title: 'Обновить код доступа',
      description:
          'Прежний код перестанет работать. Уже подключённые наблюдатели '
          'доступ не потеряют.',
      confirmLabel: 'Обновить',
      destructive: false,
    );
    if (!ok) return;
    try {
      final v = await ref.read(observerApiProvider).regenerateCode();
      if (mounted) setState(() => _code = v);
    } catch (_) {
      if (mounted) showToast(context, _connectError, error: true);
    }
  }

  void _share() {
    final code = _code;
    if (code == null) return;
    SharePlus.instance.share(ShareParams(text: 'Мой код в Teren: $code'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ObserverCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              const Text(
                'Поделитесь кодом',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              Text(
                'Код постоянный — по нему наблюдатель видит ваши данные '
                'за сегодня.',
                style: TextStyle(fontSize: 12, color: c.mutedForeground),
              ),
            ],
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: _code == null
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 36,
                          width: 140,
                          decoration: BoxDecoration(
                            color: c.muted,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      )
                    : Text(
                        _code!,
                        maxLines: 1,
                        style: AppTheme.numeric(
                          size: 28,
                        ).copyWith(letterSpacing: 6),
                      ),
              ),
              _RoundIconButton(
                icon: LucideIcons.refreshCw,
                label: 'Обновить код',
                onTap: _regenerate,
              ),
              _RoundIconButton(
                icon: LucideIcons.send,
                label: 'Отправить код',
                onTap: _share,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF15181F) : c.muted,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon, size: 20, color: c.foreground),
      ),
    );
  }
}

/// Входящий запрос на наблюдение: разрешить или отклонить.
class IncomingRequestCard extends StatelessWidget {
  const IncomingRequestCard({
    super.key,
    required this.request,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final ObservationRequest request;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = request.displayName;
    return ObserverCardShell(
      child: Column(
        spacing: 16,
        children: [
          Row(
            spacing: 12,
            children: [
              InitialAvatar(child: Text(_initial(name))),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      request.doctorClinic != null
                          ? '$name предлагает наблюдать за вашими данными'
                          : '$name хочет наблюдать за вами',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (request.doctorClinic != null)
                      Text(
                        'Врач · ${request.doctorClinic}',
                        style: TextStyle(fontSize: 12, color: c.accentText),
                      ),
                    Text(
                      'Запрос от ${dayMonth(request.requestedAt)}',
                      style: TextStyle(fontSize: 12, color: c.mutedForeground),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.primary,
                    foregroundColor: c.primaryForeground,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(
                    'Разрешить',
                    semanticsLabel: 'Разрешить наблюдение: $name',
                  ),
                ),
              ),
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : onDecline,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.foreground,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(
                    'Отклонить',
                    semanticsLabel: 'Отклонить запрос: $name',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Строка карточки с аватаром, текстом и кнопкой справа.
class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.avatar,
    required this.title,
    required this.lines,
    required this.action,
  });

  final Widget avatar;
  final String title;
  final List<Widget> lines;
  final Widget action;

  @override
  Widget build(BuildContext context) => ObserverCardShell(
    child: Row(
      spacing: 12,
      children: [
        avatar,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              ...lines,
            ],
          ),
        ),
        action,
      ],
    ),
  );
}

/// Я ввёл код, пациент ещё не подтвердил.
class PendingObservedCard extends StatelessWidget {
  const PendingObservedCard({
    super.key,
    required this.item,
    required this.onCancel,
  });

  final PendingObserved item;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _RowCard(
      avatar: const InitialAvatar(child: Icon(LucideIcons.clock)),
      title: 'Запрос отправлен',
      lines: [
        Text(
          'Ожидает подтверждения',
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
        Text(
          'Отправлен ${dayMonth(item.requestedAt)}',
          style: TextStyle(
            fontSize: 12,
            color: c.mutedForeground.withValues(alpha: 0.8),
          ),
        ),
      ],
      action: IconButton(
        tooltip: 'Отменить запрос',
        icon: Icon(LucideIcons.x, size: 18, color: c.destructive),
        onPressed: () async {
          final ok = await confirmAction(
            context,
            title: 'Отменить запрос',
            description:
                'Запрос на наблюдение будет отменён. Код можно ввести снова '
                'позже.',
            confirmLabel: 'Отменить запрос',
          );
          if (ok) onCancel();
        },
      ),
    );
  }
}

/// Тот, кто наблюдает за мной.
class ObserverTile extends StatelessWidget {
  const ObserverTile({
    super.key,
    required this.observer,
    required this.onRevoke,
  });

  final Observer observer;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _RowCard(
      avatar: InitialAvatar(child: Text(_initial(observer.displayName))),
      title: observer.displayName,
      lines: [
        if (observer.doctorClinic != null)
          Text(
            'Врач · ${observer.doctorClinic}',
            style: TextStyle(fontSize: 12, color: c.accentText),
          ),
        Text(
          'Подключён ${dayMonth(observer.linkedAt)}',
          style: TextStyle(fontSize: 12, color: c.mutedForeground),
        ),
      ],
      action: IconButton(
        tooltip: 'Отозвать доступ',
        icon: Icon(LucideIcons.trash2, size: 18, color: c.destructive),
        onPressed: () async {
          final ok = await confirmAction(
            context,
            title: 'Отозвать доступ',
            description:
                'Наблюдатель больше не будет видеть ваши данные. Чтобы '
                'вернуть доступ, поделитесь кодом снова.',
            confirmLabel: 'Отозвать',
          );
          if (ok) onRevoke();
        },
      ),
    );
  }
}

/// Сводка за сегодня по тому, за кем я наблюдаю.
class ObservedPatientCard extends StatelessWidget {
  const ObservedPatientCard({
    super.key,
    required this.patient,
    required this.onRemove,
  });

  final ObservedPatient patient;
  final VoidCallback onRemove;

  static const _avatarGradient = [Color(0xFFD3F04E), Color(0xFFA9DE5A)];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final p = patient;
    final alert = p.isCaloriesExceeded || p.isGlucoseOutOfRange;
    final initials = p.displayName
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s.characters.first.toUpperCase())
        .join();
    final label = TextStyle(
      fontSize: 12,
      color: c.foreground.withValues(alpha: 0.65),
    );
    final glucose = p.latestGlucose;

    return GestureDetector(
      onTap: () => context.push(Routes.observedPatient(p.patientId)),
      child: ObserverCardShell(
        alert: alert,
        child: Column(
          spacing: 16,
          children: [
            Row(
              spacing: 12,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: _avatarGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0A0E13),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    p.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Убрать из списка наблюдаемых',
                  icon: Icon(LucideIcons.x, size: 18, color: c.mutedForeground),
                  onPressed: () async {
                    final ok = await confirmAction(
                      context,
                      title: 'Убрать из списка наблюдаемых',
                      description:
                          'Вы перестанете видеть данные этого человека. Чтобы '
                          'возобновить доступ, потребуется новый код.',
                      confirmLabel: 'Убрать',
                    );
                    if (ok) onRemove();
                  },
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Калорий', style: label),
                    Text(
                      '${p.caloriesTotal}',
                      style: AppTheme.numeric(size: 20),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      spacing: 6,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              p.steps == null ? '—' : _thousands(p.steps!),
                              style: AppTheme.numeric(size: 12),
                            ),
                            Icon(
                              LucideIcons.footprints,
                              size: 20,
                              color: c.foreground,
                            ),
                            Text(
                              p.distanceMeters == null
                                  ? '—'
                                  : '${(p.distanceMeters! / 1000).round()} км',
                              style: AppTheme.numeric(
                                size: 12,
                                weight: FontWeight.w400,
                              ).copyWith(color: c.mutedForeground),
                            ),
                          ],
                        ),
                        GradientBar(
                          value: (p.steps ?? 0) / 10000,
                          gradient: stepsGradient,
                          track: c.foreground.withValues(alpha: 0.15),
                          trackHeight: 6,
                          fillHeight: 6,
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Глюкоза', style: label),
                    Text(
                      glucose == null
                          ? '—'
                          : formatGlucose(glucose.value, glucose.unit),
                      style: AppTheme.numeric(size: 20),
                    ),
                  ],
                ),
              ],
            ),
            if (alert)
              Row(
                spacing: 8,
                children: [
                  if (p.isCaloriesExceeded)
                    WarningBadge(text: 'Превышены калории', color: c.orange),
                  if (p.isGlucoseOutOfRange)
                    WarningBadge(text: 'Глюкоза вне нормы', color: c.red),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

String _thousands(int v) =>
    v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');
