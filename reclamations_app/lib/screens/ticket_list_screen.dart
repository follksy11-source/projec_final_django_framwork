import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/ticket_provider.dart';
import '../widgets/ticket_card.dart';
import '../widgets/filter_sheet.dart';

class TicketListScreen extends ConsumerStatefulWidget {
  const TicketListScreen({super.key});

  @override
  ConsumerState<TicketListScreen> createState() => _TicketListScreenState();
}

class _TicketListScreenState extends ConsumerState<TicketListScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    final filtres = ref.read(ticketListProvider).filtres;
    ref
        .read(ticketListProvider.notifier)
        .appliquerFiltres(filtres.copyWith(search: value));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ticketListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tickets'),
        actions: [
          // Bouton filtre avec badge si filtre actif
          Stack(children: [
            IconButton(
              icon: const Icon(Icons.filter_list),
              onPressed: () => _ouvrirFiltres(context),
            ),
            if (state.filtres.hasFilters)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.orange,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ]),
          // Réinitialiser
          if (state.filtres.hasFilters)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchCtrl.clear();
                ref.read(ticketListProvider.notifier).reinitialiserFiltres();
              },
            ),
        ],
      ),
      body: Column(children: [
        // Barre de recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearch,
            decoration: InputDecoration(
              hintText: 'Rechercher un ticket...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        _onSearch('');
                      })
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),

        // Chips des filtres actifs
        if (state.filtres.hasFilters) _FiltresActifs(filtres: state.filtres),

        // Compteur
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(children: [
            Text('${state.tickets.length} ticket(s)',
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ]),
        ),

        // Liste
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.error != null
                  ? Center(
                      child: Text('Erreur : ${state.error}',
                          style: const TextStyle(color: Colors.red)))
                  : state.tickets.isEmpty
                      ? const Center(
                          child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.inbox, size: 56, color: Colors.grey),
                            SizedBox(height: 8),
                            Text('Aucun ticket trouvé',
                                style: TextStyle(color: Colors.grey)),
                          ],
                        ))
                      : RefreshIndicator(
                          onRefresh: () =>
                              ref.read(ticketListProvider.notifier).charger(),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: state.tickets.length,
                            itemBuilder: (_, i) => TicketCard(
                              ticket: state.tickets[i],
                              onTap: () => context
                                  .push('/tickets/${state.tickets[i].id}'),
                            ),
                          ),
                        ),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/tickets/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ),
    );
  }

  void _ouvrirFiltres(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => FilterSheet(
        filtresActuels: ref.read(ticketListProvider).filtres,
        onAppliquer: (f) {
          ref.read(ticketListProvider.notifier).appliquerFiltres(f);
          Navigator.pop(context);
        },
      ),
    );
  }
}

class _FiltresActifs extends StatelessWidget {
  final FiltresTicket filtres;
  const _FiltresActifs({required this.filtres});

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];
    if (filtres.statut != null) chips.add(_Chip(filtres.statut!));
    if (filtres.priorite != null) chips.add(_Chip(filtres.priorite!));
    if (filtres.typeTicket != null) chips.add(_Chip(filtres.typeTicket!));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(children: chips),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  const _Chip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Text(label,
          style: TextStyle(
              color: Colors.blue.shade700,
              fontSize: 12,
              fontWeight: FontWeight.w500)),
    );
  }
}
