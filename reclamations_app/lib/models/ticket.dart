class Commentaire {
  final int id;
  final String auteurNom;
  final String contenu;
  final String date;
  final bool estInterne;

  Commentaire({
    required this.id,
    required this.auteurNom,
    required this.contenu,
    required this.date,
    required this.estInterne,
  });

  factory Commentaire.fromJson(Map<String, dynamic> json) {
    final auteur = json['auteur'] as Map<String, dynamic>?;
    return Commentaire(
      id: json['id'],
      auteurNom: auteur?['full_name'] ?? 'Inconnu',
      contenu: json['contenu'] ?? '',
      date: json['date'] ?? '',
      estInterne: json['est_interne'] ?? false,
    );
  }
}

class HistoriqueStatut {
  final int id;
  final String ancienStatut;
  final String nouveauStatut;
  final String date;
  final String modifiePar;
  final String motif;

  HistoriqueStatut({
    required this.id,
    required this.ancienStatut,
    required this.nouveauStatut,
    required this.date,
    required this.modifiePar,
    required this.motif,
  });

  factory HistoriqueStatut.fromJson(Map<String, dynamic> json) {
    final user = json['modifie_par'] as Map<String, dynamic>?;
    return HistoriqueStatut(
      id: json['id'],
      ancienStatut: json['ancien_statut'] ?? '',
      nouveauStatut: json['nouveau_statut'] ?? '',
      date: json['date_changement'] ?? '',
      modifiePar: user?['full_name'] ?? 'Inconnu',
      motif: json['motif'] ?? '',
    );
  }
}

class Ticket {
  final int id;
  final String titre;
  final String description;
  final String typeTicket;
  final String statut;
  final String priorite;
  final String auteurNom;
  final String dateCreation;
  final String? assigneA;
  final bool estEnRetard;
  final double? dureeTraitement;
  final int nbVues;
  final int? noteSatisfaction;
  final List<Commentaire> commentaires;
  final List<HistoriqueStatut> historique;

  Ticket({
    required this.id,
    required this.titre,
    required this.description,
    required this.typeTicket,
    required this.statut,
    required this.priorite,
    required this.auteurNom,
    required this.dateCreation,
    this.assigneA,
    this.estEnRetard = false,
    this.dureeTraitement,
    this.nbVues = 0,
    this.noteSatisfaction,
    this.commentaires = const [],
    this.historique = const [],
  });

  factory Ticket.fromJson(Map<String, dynamic> json) {
    final auteur = json['auteur'] as Map<String, dynamic>?;
    final assigne = json['assigne_a'] as Map<String, dynamic>?;
    return Ticket(
      id: json['id'],
      titre: json['titre'] ?? '',
      description: json['description'] ?? '',
      typeTicket: json['type_ticket'] ?? '',
      statut: json['statut'] ?? '',
      priorite: json['priorite'] ?? '',
      auteurNom: auteur?['full_name'] ?? 'Inconnu',
      dateCreation: json['date_creation'] ?? '',
      assigneA: assigne?['full_name'],
      estEnRetard: json['est_en_retard'] ?? false,
      dureeTraitement: (json['duree_traitement'] as num?)?.toDouble(),
      nbVues: json['nb_vues'] ?? 0,
      noteSatisfaction: json['note_satisfaction'],
      commentaires: (json['commentaires'] as List<dynamic>? ?? [])
          .map((c) => Commentaire.fromJson(c))
          .toList(),
      historique: (json['historique'] as List<dynamic>? ?? [])
          .map((h) => HistoriqueStatut.fromJson(h))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'titre': titre,
        'description': description,
        'type_ticket': typeTicket,
        'priorite': priorite,
      };
}
