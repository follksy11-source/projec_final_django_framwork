import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../providers/stats_provider.dart';
import '../providers/ticket_provider.dart';
import '../providers/auth_provider.dart';
import '../models/statistiques.dart';
import '../models/ticket.dart';
import '../widgets/ticket_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/filter_sheet.dart';
import '../app_theme.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(statsProvider.notifier).charger();
              ref.read(ticketListProvider.notifier).charger();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart), text: 'Statistiques'),
            Tab(icon: Icon(Icons.list_alt), text: 'Tickets'),
            Tab(icon: Icon(Icons.people), text: 'Assignation'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _StatsTab(),
          _TicketsTab(),
          _AssignationTab(),
        ],
      ),
    );
  }
}

// ================================================================
//  ONGLET 1 — Statistiques
// ================================================================
class _StatsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncStats = ref.watch(statsProvider);
    return asyncStats.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Erreur : $e', style: const TextStyle(color: Colors.red)),
          TextButton(
            onPressed: () => ref.read(statsProvider.notifier).charger(),
            child: const Text('Réessayer'),
          ),
        ]),
      ),
      data: (stats) => RefreshIndicator(
        onRefresh: () => ref.read(statsProvider.notifier).charger(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _KpiRow(stats: stats),
              const SizedBox(height: 20),
              const Text('Tickets par statut',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _StatutChart(parStatut: stats.parStatut),
              const SizedBox(height: 20),
              const Text('Tickets par priorité',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _PrioriteChart(parPriorite: stats.parPriorite),
              const SizedBox(height: 20),
              const Text('Tickets par type',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _TypeChart(parType: stats.parType),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================================================
//  ONGLET 2 — Gestion des tickets
// ================================================================
class _TicketsTab extends ConsumerStatefulWidget {
  @override
  ConsumerState<_TicketsTab> createState() => _TicketsTabState();
}

class _TicketsTabState extends ConsumerState<_TicketsTab> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ticketListProvider);

    return Column(children: [
      // Barre recherche + filtre
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) {
                final f = ref.read(ticketListProvider).filtres;
                ref
                    .read(ticketListProvider.notifier)
                    .appliquerFiltres(f.copyWith(search: v));
              },
              decoration: InputDecoration(
                hintText: 'Rechercher...',
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          final f = ref.read(ticketListProvider).filtres;
                          ref
                              .read(ticketListProvider.notifier)
                              .appliquerFiltres(f.copyWith(search: ''));
                        })
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              shape: const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(20))),
              builder: (_) => FilterSheet(
                filtresActuels: ref.read(ticketListProvider).filtres,
                onAppliquer: (f) {
                  ref.read(ticketListProvider.notifier).appliquerFiltres(f);
                  Navigator.pop(context);
                },
              ),
            ),
          ),
          if (state.filtres.hasFilters)
            IconButton(
              icon: const Icon(Icons.clear, color: Colors.red),
              onPressed: () {
                _searchCtrl.clear();
                ref.read(ticketListProvider.notifier).reinitialiserFiltres();
              },
            ),
        ]),
      ),

      // Compteur
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
                          Text('Aucun ticket',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ))
                    : RefreshIndicator(
                        onRefresh: () =>
                            ref.read(ticketListProvider.notifier).charger(),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: state.tickets.length,
                          itemBuilder: (_, i) {
                            final ticket = state.tickets[i];
                            return _AdminTicketCard(ticket: ticket);
                          },
                        ),
                      ),
      ),
    ]);
  }
}

// Carte ticket avec actions rapides admin
class _AdminTicketCard extends ConsumerWidget {
  final Ticket ticket;
  const _AdminTicketCard({required this.ticket});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(children: [
        // Info ticket
        ListTile(
          onTap: () => context.push('/tickets/${ticket.id}'),
          title: Text(ticket.titre,
              style: const TextStyle(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis),
          subtitle: Text(
            'Par ${ticket.auteurNom} · ${ticket.typeTicket}',
            style: const TextStyle(fontSize: 12),
          ),
          trailing: StatusBadge(statut: ticket.statut),
        ),

        // Actions rapides
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Row(children: [
            // Changer statut
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.sync, size: 14),
                label: const Text('Statut', style: TextStyle(fontSize: 12)),
                onPressed: () => _dialogStatut(context, ref, ticket),
              ),
            ),
            const SizedBox(width: 8),
            // Assigner
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.person_add, size: 14),
                label: const Text('Assigner', style: TextStyle(fontSize: 12)),
                onPressed: () => _dialogAssigner(context, ref, ticket),
              ),
            ),
            const SizedBox(width: 8),
            // Voir détail
            IconButton(
              icon: const Icon(Icons.open_in_new,
                  size: 18, color: AppTheme.primary),
              onPressed: () => context.push('/tickets/${ticket.id}'),
            ),
          ]),
        ),
      ]),
    );
  }

  void _dialogStatut(BuildContext context, WidgetRef ref, Ticket ticket) {
    final motifCtrl = TextEditingController();
    String? nouveauStatut;
    final statuts = ['OUVERT', 'EN_COURS', 'RESOLU', 'CLOS']
        .where((s) => s != ticket.statut)
        .toList();

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Changer le statut'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              hint: const Text('Choisir un statut'),
              value: nouveauStatut,
              items: statuts
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setS(() => nouveauStatut = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: motifCtrl,
              decoration: const InputDecoration(
                labelText: 'Motif (optionnel)',
                border: OutlineInputBorder(),
              ),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: nouveauStatut == null
                  ? null
                  : () async {
                      Navigator.pop(ctx);
                      await ref
                          .read(ticketDetailProvider(ticket.id).notifier)
                          .changerStatut(nouveauStatut!, motif: motifCtrl.text);
                      ref.read(ticketListProvider.notifier).charger();
                    },
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
  }

  void _dialogAssigner(BuildContext context, WidgetRef ref, Ticket ticket) {
    showDialog(
      context: context,
      builder: (_) => _AssignerDialog(ticket: ticket),
    );
  }
}

// Dialog assignation
class _AssignerDialog extends ConsumerStatefulWidget {
  final Ticket ticket;
  const _AssignerDialog({required this.ticket});

  @override
  ConsumerState<_AssignerDialog> createState() => _AssignerDialogState();
}

class _AssignerDialogState extends ConsumerState<_AssignerDialog> {
  int? _techId;
  bool _loading = false;
  String? _error;

  final _techProvider = FutureProvider<List<Map<String, dynamic>>>(
    (ref) async {
      final service = ref.read(ticketServiceProvider);
      final response = await service.getTechniciens();
      return response;
    },
  );

  @override
  Widget build(BuildContext context) {
    final asyncTechs = ref.watch(_techProvider);

    return AlertDialog(
      title: const Text('Assigner à un technicien'),
      content: asyncTechs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            Text('Erreur : $e', style: const TextStyle(color: Colors.red)),
        data: (techs) => techs.isEmpty
            ? const Text('Aucun technicien disponible.')
            : DropdownButtonFormField<int>(
                hint: const Text('Choisir un technicien'),
                value: _techId,
                items: techs
                    .map((t) => DropdownMenuItem<int>(
                          value: t['id'] as int,
                          child: Text(t['full_name'] ?? ''),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _techId = v),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _techId == null || _loading
              ? null
              : () async {
                  setState(() => _loading = true);
                  try {
                    await ref
                        .read(ticketDetailProvider(widget.ticket.id).notifier)
                        .assigner(_techId!);
                    ref.read(ticketListProvider.notifier).charger();
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    setState(() {
                      _loading = false;
                      _error = e.toString();
                    });
                  }
                },
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Text('Assigner'),
        ),
      ],
    );
  }
}

// ================================================================
//  ONGLET 3 — Assignation rapide tickets ouverts
// ================================================================
class _AssignationTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ticketListProvider);
    final ticketsOuverts = state.tickets
        .where((t) => t.statut == 'OUVERT' && t.assigneA == null)
        .toList();

    return ticketsOuverts.isEmpty
        ? const Center(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_outline, size: 56, color: Colors.green),
              SizedBox(height: 8),
              Text('Tous les tickets sont assignés !',
                  style: TextStyle(color: Colors.grey)),
            ],
          ))
        : Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const Icon(Icons.warning_amber, color: Colors.orange, size: 18),
                const SizedBox(width: 8),
                Text(
                  '${ticketsOuverts.length} ticket(s) non assigné(s)',
                  style: const TextStyle(
                      color: Colors.orange, fontWeight: FontWeight.w600),
                ),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: ticketsOuverts.length,
                itemBuilder: (_, i) =>
                    _AdminTicketCard(ticket: ticketsOuverts[i]),
              ),
            ),
          ]);
  }
}

// ================================================================
//  KPI + Graphiques (inchangés)
// ================================================================
class _KpiRow extends StatelessWidget {
  final Statistiques stats;
  const _KpiRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(children: [
        Expanded(
            child: _KpiCard(
                label: 'Total',
                value: '${stats.total}',
                icon: Icons.confirmation_number,
                color: AppTheme.primary)),
        const SizedBox(width: 12),
        Expanded(
            child: _KpiCard(
                label: 'Ouverts',
                value: '${stats.parStatut['OUVERT'] ?? 0}',
                icon: Icons.inbox,
                color: AppTheme.statutOuvert)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
            child: _KpiCard(
                label: 'En cours',
                value: '${stats.parStatut['EN_COURS'] ?? 0}',
                icon: Icons.pending,
                color: AppTheme.statutEnCours)),
        const SizedBox(width: 12),
        Expanded(
            child: _KpiCard(
                label: 'Résolus',
                value: '${stats.parStatut['RESOLU'] ?? 0}',
                icon: Icons.check_circle,
                color: AppTheme.statutResolu)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
            child: _KpiCard(
                label: 'Moy. résolution',
                value: stats.moyenneResolutionHeures != null
                    ? '${stats.moyenneResolutionHeures}h'
                    : 'N/A',
                icon: Icons.timer,
                color: Colors.purple)),
        const SizedBox(width: 12),
        Expanded(
            child: _KpiCard(
                label: 'Note moyenne',
                value: stats.noteMoyenne != null
                    ? '${stats.noteMoyenne}/5'
                    : 'N/A',
                icon: Icons.star,
                color: Colors.amber)),
      ]),
    ]);
  }
}

class _KpiCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _KpiCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
      ]),
    );
  }
}

class _StatutChart extends StatelessWidget {
  final Map<String, int> parStatut;
  const _StatutChart({required this.parStatut});

  @override
  Widget build(BuildContext context) {
    final colors = {
      'OUVERT': AppTheme.statutOuvert,
      'EN_COURS': AppTheme.statutEnCours,
      'RESOLU': AppTheme.statutResolu,
      'CLOS': AppTheme.statutClos,
    };
    final sections = parStatut.entries
        .where((e) => e.value > 0)
        .map((e) => PieChartSectionData(
              value: e.value.toDouble(),
              color: colors[e.key] ?? Colors.grey,
              title: '${e.value}',
              radius: 80,
              titleStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14),
            ))
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          SizedBox(
            height: 200,
            child: sections.isEmpty
                ? const Center(child: Text('Aucune donnée'))
                : PieChart(PieChartData(
                    sections: sections,
                    sectionsSpace: 3,
                    centerSpaceRadius: 40)),
          ),
          const SizedBox(height: 12),
          Wrap(
              spacing: 16,
              children: parStatut.entries
                  .map((e) => Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                                color: colors[e.key], shape: BoxShape.circle)),
                        const SizedBox(width: 4),
                        Text('${e.key} (${e.value})',
                            style: const TextStyle(fontSize: 12)),
                      ]))
                  .toList()),
        ]),
      ),
    );
  }
}

class _PrioriteChart extends StatelessWidget {
  final Map<String, int> parPriorite;
  const _PrioriteChart({required this.parPriorite});

  @override
  Widget build(BuildContext context) {
    final colors = {
      'CRITIQUE': AppTheme.prioCritique,
      'HAUTE': AppTheme.prioHaute,
      'NORMALE': AppTheme.prioNormale,
      'BASSE': AppTheme.prioBasse,
    };
    final ordre = ['CRITIQUE', 'HAUTE', 'NORMALE', 'BASSE'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: ordre.map((p) {
            final val = parPriorite[p] ?? 0;
            final total = parPriorite.values.fold(0, (a, b) => a + b);
            final pct = total > 0 ? val / total : 0.0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(
                    width: 70,
                    child: Text(p, style: const TextStyle(fontSize: 12))),
                Expanded(
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: Colors.grey.shade200,
                    valueColor:
                        AlwaysStoppedAnimation(colors[p] ?? Colors.grey),
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Text('$val',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
              ]),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _TypeChart extends StatelessWidget {
  final Map<String, int> parType;
  const _TypeChart({required this.parType});

  @override
  Widget build(BuildContext context) {
    final ordre = ['INCIDENT', 'RECLAMATION', 'DEMANDE'];
    final labels = {
      'INCIDENT': 'Incident',
      'RECLAMATION': 'Réclamation',
      'DEMANDE': 'Demande',
    };
    final couleurs = [AppTheme.primary, Colors.purple, Colors.teal];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 200,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: (parType.values.isEmpty
                      ? 1
                      : parType.values.reduce((a, b) => a > b ? a : b) + 2)
                  .toDouble(),
              barGroups: List.generate(ordre.length, (i) {
                final key = ordre[i];
                return BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: (parType[key] ?? 0).toDouble(),
                    color: couleurs[i],
                    width: 40,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ]);
              }),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (v, _) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(labels[ordre[v.toInt()]] ?? '',
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (v, _) => Text('${v.toInt()}',
                        style: const TextStyle(fontSize: 10)),
                  ),
                ),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ),
    );
  }
}
