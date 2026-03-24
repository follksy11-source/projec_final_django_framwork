import 'package:flutter/material.dart';
import '../providers/ticket_provider.dart';
import '../app_theme.dart';

class FilterSheet extends StatefulWidget {
  final FiltresTicket filtresActuels;
  final ValueChanged<FiltresTicket> onAppliquer;

  const FilterSheet({
    super.key,
    required this.filtresActuels,
    required this.onAppliquer,
  });

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late String? _statut;
  late String? _priorite;
  late String? _type;
  late String _ordering;

  @override
  void initState() {
    super.initState();
    _statut = widget.filtresActuels.statut;
    _priorite = widget.filtresActuels.priorite;
    _type = widget.filtresActuels.typeTicket;
    _ordering = widget.filtresActuels.ordering;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Filtres',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),

            // Statut
            const Text('Statut', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ChipsSelector(
              options: const ['OUVERT', 'EN_COURS', 'RESOLU', 'CLOS'],
              labels: const ['Ouvert', 'En cours', 'Résolu', 'Clos'],
              selected: _statut,
              onSelected: (v) => setState(() => _statut = v),
              color: (v) => AppTheme.couleurStatut(v),
            ),
            const SizedBox(height: 14),

            // Priorité
            const Text('Priorité',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ChipsSelector(
              options: const ['CRITIQUE', 'HAUTE', 'NORMALE', 'BASSE'],
              labels: const ['Critique', 'Haute', 'Normale', 'Basse'],
              selected: _priorite,
              onSelected: (v) => setState(() => _priorite = v),
              color: (v) => AppTheme.couleurPriorite(v),
            ),
            const SizedBox(height: 14),

            // Type
            const Text('Type', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _ChipsSelector(
              options: const ['INCIDENT', 'RECLAMATION', 'DEMANDE'],
              labels: const ['Incident', 'Réclamation', 'Demande'],
              selected: _type,
              onSelected: (v) => setState(() => _type = v),
              color: (_) => AppTheme.primary,
            ),
            const SizedBox(height: 14),

            // Tri
            const Text('Trier par',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _ordering,
              items: const [
                DropdownMenuItem(
                    value: '-date_creation', child: Text('Plus récent')),
                DropdownMenuItem(
                    value: 'date_creation', child: Text('Plus ancien')),
                DropdownMenuItem(value: 'priorite', child: Text('Priorité')),
                DropdownMenuItem(value: 'statut', child: Text('Statut')),
              ],
              onChanged: (v) => setState(() => _ordering = v!),
            ),
            const SizedBox(height: 20),

            // Boutons
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _statut = null;
                      _priorite = null;
                      _type = null;
                      _ordering = '-date_creation';
                    });
                  },
                  child: const Text('Réinitialiser'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => widget.onAppliquer(
                    FiltresTicket(
                      statut: _statut,
                      priorite: _priorite,
                      typeTicket: _type,
                      ordering: _ordering,
                      search: widget.filtresActuels.search,
                    ),
                  ),
                  child: const Text('Appliquer'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _ChipsSelector extends StatelessWidget {
  final List<String> options;
  final List<String> labels;
  final String? selected;
  final ValueChanged<String?> onSelected;
  final Color Function(String) color;

  const _ChipsSelector({
    required this.options,
    required this.labels,
    required this.selected,
    required this.onSelected,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: List.generate(
        options.length,
        (i) => ChoiceChip(
          label: Text(labels[i]),
          selected: selected == options[i],
          selectedColor: color(options[i]).withOpacity(0.2),
          onSelected: (v) => onSelected(v ? options[i] : null),
        ),
      ),
    );
  }
}
