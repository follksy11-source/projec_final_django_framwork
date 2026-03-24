// lib/widgets/priorite_badge.dart
import 'package:flutter/material.dart';
import '../app_theme.dart';

class PrioriteBadge extends StatelessWidget {
  final String priorite;
  const PrioriteBadge({super.key, required this.priorite});

  IconData get _icon {
    switch (priorite) {
      case 'CRITIQUE':
        return Icons.keyboard_double_arrow_up;
      case 'HAUTE':
        return Icons.keyboard_arrow_up;
      case 'BASSE':
        return Icons.keyboard_arrow_down;
      default:
        return Icons.remove;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.couleurPriorite(priorite);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(_icon, color: color, size: 14),
      const SizedBox(width: 2),
      Text(priorite,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    ]);
  }
}
