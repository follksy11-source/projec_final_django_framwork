import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/ticket_provider.dart';
import '../providers/auth_provider.dart';
import '../models/ticket.dart';
import '../widgets/status_badge.dart';
import '../widgets/priorite_badge.dart';
import '../app_theme.dart';

class TicketDetailScreen extends ConsumerStatefulWidget {
  final int ticketId;
  const TicketDetailScreen({super.key, required this.ticketId});

  @override
  ConsumerState<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  final _commentCtrl = TextEditingController();
  bool _estInterne = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd/MM/yyyy HH:mm', 'fr').format(dt);
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncTicket = ref.watch(ticketDetailProvider(widget.ticketId));
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail du ticket'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref
                .read(ticketDetailProvider(widget.ticketId).notifier)
                .charger(),
          ),
        ],
      ),
      body: asyncTicket.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 8),
              Text('$e', style: const TextStyle(color: Colors.red)),
              TextButton(
                onPressed: () => ref
                    .read(ticketDetailProvider(widget.ticketId).notifier)
                    .charger(),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
        data: (ticket) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoCard(ticket: ticket, formatDate: _formatDate),
              const SizedBox(height: 12),

              // Actions technicien/admin
              if (user?.isTechnicien == true || user?.isAdmin == true) ...[
                _ActionsTechnicien(ticket: ticket, ticketId: widget.ticketId),
                const SizedBox(height: 12),
              ],

              // Note satisfaction (citoyen, ticket résolu)
              if (user?.isCitoyen == true &&
                  ticket.statut == 'RESOLU' &&
                  ticket.noteSatisfaction == null) ...[
                _NoteSatisfaction(ticketId: widget.ticketId),
                const SizedBox(height: 12),
              ],

              // Historique
              _HistoriqueSection(
                  historique: ticket.historique, formatDate: _formatDate),
              const SizedBox(height: 12),

              // Commentaires
              _CommentairesSection(
                commentaires: ticket.commentaires,
                formatDate: _formatDate,
                user: user,
                commentCtrl: _commentCtrl,
                estInterne: _estInterne,
                onToggleInterne: (v) => setState(() => _estInterne = v),
                onEnvoyer: () async {
                  if (_commentCtrl.text.trim().isEmpty) return;
                  await ref
                      .read(ticketDetailProvider(widget.ticketId).notifier)
                      .commenter(_commentCtrl.text.trim(),
                          estInterne: _estInterne);
                  _commentCtrl.clear();
                  setState(() => _estInterne = false);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Info principale ----
class _InfoCard extends StatelessWidget {
  final Ticket ticket;
  final String Function(String) formatDate;
  const _InfoCard({required this.ticket, required this.formatDate});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(ticket.titre,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              StatusBadge(statut: ticket.statut),
            ]),
            const SizedBox(height: 12),
            Text(ticket.description,
                style: const TextStyle(fontSize: 14, height: 1.5)),
            const Divider(height: 24),
            _InfoRow(
                icon: Icons.flag,
                label: 'Priorité',
                child: PrioriteBadge(priorite: ticket.priorite)),
            _InfoRow(
                icon: Icons.category, label: 'Type', text: ticket.typeTicket),
            _InfoRow(
                icon: Icons.person, label: 'Auteur', text: ticket.auteurNom),
            if (ticket.assigneA != null)
              _InfoRow(
                  icon: Icons.engineering,
                  label: 'Assigné à',
                  text: ticket.assigneA!),
            _InfoRow(
                icon: Icons.calendar_today,
                label: 'Créé le',
                text: formatDate(ticket.dateCreation)),
            if (ticket.dureeTraitement != null)
              _InfoRow(
                  icon: Icons.timer,
                  label: 'Durée de traitement',
                  text: '${ticket.dureeTraitement}h'),
            if (ticket.noteSatisfaction != null)
              _InfoRow(
                  icon: Icons.star,
                  label: 'Note',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      5,
                      (i) => Icon(
                        i < ticket.noteSatisfaction!
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                        size: 18,
                      ),
                    ),
                  )),
            if (ticket.estEnRetard)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: const Row(children: [
                  Icon(Icons.warning_amber, color: Colors.red, size: 16),
                  SizedBox(width: 6),
                  Text('Ce ticket est en retard',
                      style: TextStyle(color: Colors.red, fontSize: 13)),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? text;
  final Widget? child;
  const _InfoRow(
      {required this.icon, required this.label, this.text, this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text('$label : ',
            style: const TextStyle(color: Colors.grey, fontSize: 13)),
        child ??
            Text(text ?? '',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

// ---- Actions technicien ----
class _ActionsTechnicien extends ConsumerWidget {
  final Ticket ticket;
  final int ticketId;
  const _ActionsTechnicien({required this.ticket, required this.ticketId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statuts = ['OUVERT', 'EN_COURS', 'RESOLU', 'CLOS']
        .where((s) => s != ticket.statut)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Actions',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            const Text('Changer le statut :', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: statuts
                  .map((s) => ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.couleurStatut(s),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                        onPressed: () => _changerStatut(context, ref, s),
                        child: Text(_labelStatut(s),
                            style: const TextStyle(fontSize: 12)),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _changerStatut(BuildContext context, WidgetRef ref, String statut) {
    final motifCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Passer en "${_labelStatut(statut)}"'),
        content: TextField(
          controller: motifCtrl,
          decoration: const InputDecoration(
            labelText: 'Motif (optionnel)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref
                  .read(ticketDetailProvider(ticketId).notifier)
                  .changerStatut(statut, motif: motifCtrl.text);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  String _labelStatut(String s) {
    switch (s) {
      case 'OUVERT':
        return 'Ouvert';
      case 'EN_COURS':
        return 'En cours';
      case 'RESOLU':
        return 'Résolu';
      case 'CLOS':
        return 'Clos';
      default:
        return s;
    }
  }
}

// ---- Note satisfaction ----
class _NoteSatisfaction extends ConsumerStatefulWidget {
  final int ticketId;
  const _NoteSatisfaction({required this.ticketId});

  @override
  ConsumerState<_NoteSatisfaction> createState() => _NoteSatisfactionState();
}

class _NoteSatisfactionState extends ConsumerState<_NoteSatisfaction> {
  int _note = 0;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.amber.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Votre avis',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            const Text('Votre ticket est résolu. Notez la qualité du service :',
                style: TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              ...List.generate(
                5,
                (i) => IconButton(
                  icon: Icon(
                    i < _note ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                  ),
                  onPressed: () => setState(() => _note = i + 1),
                ),
              ),
              const Spacer(),
              if (_note > 0)
                ElevatedButton(
                  onPressed: () => ref
                      .read(ticketDetailProvider(widget.ticketId).notifier)
                      .noter(_note),
                  child: const Text('Envoyer'),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

// ---- Historique ----
class _HistoriqueSection extends StatelessWidget {
  final List<HistoriqueStatut> historique;
  final String Function(String) formatDate;
  const _HistoriqueSection(
      {required this.historique, required this.formatDate});

  @override
  Widget build(BuildContext context) {
    if (historique.isEmpty) return const SizedBox();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Historique',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            ...historique.map((h) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.couleurStatut(h.nouveauStatut),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${h.ancienStatut} → ${h.nouveauStatut}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            if (h.motif.isNotEmpty)
                              Text(h.motif,
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey)),
                            Text(
                              '${h.modifiePar} · ${formatDate(h.date)}',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

// ---- Commentaires ----
class _CommentairesSection extends StatelessWidget {
  final List<Commentaire> commentaires;
  final String Function(String) formatDate;
  final dynamic user;
  final TextEditingController commentCtrl;
  final bool estInterne;
  final ValueChanged<bool> onToggleInterne;
  final VoidCallback onEnvoyer;

  const _CommentairesSection({
    required this.commentaires,
    required this.formatDate,
    required this.user,
    required this.commentCtrl,
    required this.estInterne,
    required this.onToggleInterne,
    required this.onEnvoyer,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Commentaires (${commentaires.length})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),
            if (commentaires.isEmpty)
              const Text('Aucun commentaire pour le moment.',
                  style: TextStyle(color: Colors.grey)),
            ...commentaires.map(
                (c) => _CommentCard(commentaire: c, formatDate: formatDate)),
            const Divider(height: 24),

            // Saisie commentaire
            TextField(
              controller: commentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Ajouter un commentaire...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              if (user?.isTechnicien == true || user?.isAdmin == true) ...[
                Checkbox(
                  value: estInterne,
                  onChanged: (v) => onToggleInterne(v ?? false),
                ),
                const Text('Commentaire interne',
                    style: TextStyle(fontSize: 13)),
                const Spacer(),
              ],
              ElevatedButton.icon(
                onPressed: onEnvoyer,
                icon: const Icon(Icons.send, size: 16),
                label: const Text('Envoyer'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _CommentCard extends StatelessWidget {
  final Commentaire commentaire;
  final String Function(String) formatDate;
  const _CommentCard({required this.commentaire, required this.formatDate});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: commentaire.estInterne
            ? Colors.orange.shade50
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: commentaire.estInterne
              ? Colors.orange.shade200
              : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(commentaire.auteurNom,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            if (commentaire.estInterne) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('Interne',
                    style: TextStyle(fontSize: 10, color: Colors.orange)),
              ),
            ],
            const Spacer(),
            Text(formatDate(commentaire.date),
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
          const SizedBox(height: 6),
          Text(commentaire.contenu, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
