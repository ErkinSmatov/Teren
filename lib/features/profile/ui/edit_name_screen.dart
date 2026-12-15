import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/settings_api.dart';

class EditNameScreen extends ConsumerStatefulWidget {
  const EditNameScreen({super.key});

  @override
  ConsumerState<EditNameScreen> createState() => _EditNameScreenState();
}

class _EditNameScreenState extends ConsumerState<EditNameScreen> {
  final _name = TextEditingController();
  var _filled = false;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(settingsApiProvider).updateName(name);
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        showToast(context, 'Не удалось сохранить имя', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Подставляем текущее имя один раз, когда оно пришло.
    final current = ref.watch(rawUserNameProvider).value;
    if (!_filled && current != null) {
      _filled = true;
      _name.text = current;
    }
    return AppScreen(
      title: 'Имя',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ScreenTitle(
            title: 'Как вас зовут?',
            description: 'Имя видно в профиле и наблюдателям.',
          ),
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.givenName],
            decoration: const InputDecoration(hintText: 'Имя'),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      footer: PrimaryButton(
        label: 'Сохранить',
        loading: _saving,
        onPressed: _name.text.trim().isEmpty ? null : _save,
      ),
    );
  }
}
