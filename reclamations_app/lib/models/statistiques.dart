class Statistiques {
  final int total;
  final Map<String, int> parStatut;
  final Map<String, int> parPriorite;
  final Map<String, int> parType;
  final double? moyenneResolutionHeures;
  final double? noteMoyenne;

  Statistiques({
    required this.total,
    required this.parStatut,
    required this.parPriorite,
    required this.parType,
    this.moyenneResolutionHeures,
    this.noteMoyenne,
  });

  factory Statistiques.fromJson(Map<String, dynamic> json) {
    return Statistiques(
      total: json['total'] ?? 0,
      parStatut: Map<String, int>.from(
          (json['par_statut'] as Map).map((k, v) => MapEntry(k, v as int))),
      parPriorite: Map<String, int>.from(
          (json['par_priorite'] as Map).map((k, v) => MapEntry(k, v as int))),
      parType: Map<String, int>.from(
          (json['par_type'] as Map).map((k, v) => MapEntry(k, v as int))),
      moyenneResolutionHeures:
          (json['moyenne_resolution_heures'] as num?)?.toDouble(),
      noteMoyenne: (json['note_moyenne'] as num?)?.toDouble(),
    );
  }
}
