import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Диалог подтверждения. true — пользователь согласился.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String description,
  required String confirmLabel,
  bool destructive = true,
}) async {
  final c = context.colors;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(description),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Отмена'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: destructive
              ? TextButton.styleFrom(foregroundColor: c.destructive)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok == true;
}
