import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../shared/widgets/placeholder_screen.dart';

/// Наблюдатели и наблюдаемые. Перенос — фаза F.
class MapsScreen extends StatelessWidget {
  const MapsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderScreen(icon: LucideIcons.idCardLanyard, title: 'Карты');
}
