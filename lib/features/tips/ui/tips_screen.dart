import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../shared/widgets/placeholder_screen.dart';

class TipsScreen extends StatelessWidget {
  const TipsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    icon: LucideIcons.messageSquareText,
    title: 'Советы',
  );
}
