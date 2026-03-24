import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/stats_provider.dart';
import '../models/statistiques.dart';
import '../app_theme.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncStats = ref.watch(statsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(statsProvider.notifier).charger(),
          ),
        ],
      ),
      body: asyncStats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('Erreur : $e', style: const TextStyle(color: Colors.red)),
        ),
        data: (stats) => RefreshIndicator(
          onRefresh: () => ref.read(statsProvider.notifier).charger(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // KPI Cards
                _KpiRow(stats: stats),
                const SizedBox(height: 20),

                // Graphique statuts
                const Text('Tickets par statut',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _StatutChart(parStatut: stats.parStatut),
                const SizedBox(height: 20),

                // Graphique priorités
                const Text('Tickets par priorité',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _PrioriteChart(parPriorite: stats.parPriorite),
                const SizedBox(height: 20),

                // Graphique types
                const Text('Tickets par type',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _TypeChart(parType: stats.parType),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---- KPI ----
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
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _KpiCard(
            label: 'Ouverts',
            value: '${stats.parStatut['OUVERT'] ?? 0}',
            icon: Icons.inbox,
            color: AppTheme.statutOuvert,
          ),
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: _KpiCard(
            label: 'En cours',
            value: '${stats.parStatut['EN_COURS'] ?? 0}',
            icon: Icons.pending,
            color: AppTheme.statutEnCours,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _KpiCard(
            label: 'Résolus',
            value: '${stats.parStatut['RESOLU'] ?? 0}',
            icon: Icons.check_circle,
            color: AppTheme.statutResolu,
          ),
        ),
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
            color: Colors.purple,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _KpiCard(
            label: 'Note moyenne',
            value: stats.noteMoyenne != null ? '${stats.noteMoyenne}/5' : 'N/A',
            icon: Icons.star,
            color: Colors.amber,
          ),
        ),
      ]),
    ]);
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: color)),
            Text(label,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ]),
    );
  }
}

// ---- Graphique statuts ----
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
                    centerSpaceRadius: 40,
                  )),
          ),
          const SizedBox(height: 12),
          // Légende
          Wrap(
            spacing: 16,
            children: parStatut.entries
                .map((e) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                                color: colors[e.key], shape: BoxShape.circle)),
                        const SizedBox(width: 4),
                        Text('${e.key} (${e.value})',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ))
                .toList(),
          ),
        ]),
      ),
    );
  }
}

// ---- Graphique priorités ----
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
                  child: Text(p, style: const TextStyle(fontSize: 12)),
                ),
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

// ---- Graphique types ----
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
    final couleurs = [
      AppTheme.primary,
      Colors.purple,
      Colors.teal,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          // <- hauteur fixe obligatoire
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
                      child: Text(
                        labels[ordre[v.toInt()]] ?? '',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (v, _) => Text(
                      '${v.toInt()}',
                      style: const TextStyle(fontSize: 10),
                    ),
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
