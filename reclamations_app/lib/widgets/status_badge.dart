// lib/widgets/status_badge.dart
import 'package:flutter/material.dart';
import '../app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String statut;
  const StatusBadge({super.key, required this.statut});

  String get _label {
    switch (statut) {
      case 'OUVERT':
        return 'Ouvert';
      case 'EN_COURS':
        return 'En cours';
      case 'RESOLU':
        return 'Résolu';
      case 'CLOS':
        return 'Clos';
      default:
        return statut;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.couleurStatut(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(_label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
