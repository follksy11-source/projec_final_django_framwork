import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF006743);
  static const Color secondary = Color(0xFF004D32);
  static const Color accent = Color(0xFF00A86B);

  static const Color statutOuvert = Color(0xFF1976D2);
  static const Color statutEnCours = Color(0xFFF57C00);
  static const Color statutResolu = Color(0xFF388E3C);
  static const Color statutClos = Color(0xFF757575);

  static const Color prioCritique = Color(0xFFD32F2F);
  static const Color prioHaute = Color(0xFFF57C00);
  static const Color prioNormale = Color(0xFF1976D2);
  static const Color prioBasse = Color(0xFF388E3C);

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          primary: primary,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: primary, width: 2),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

  // Couleur selon statut
  static Color couleurStatut(String statut) {
    switch (statut) {
      case 'OUVERT':
        return statutOuvert;
      case 'EN_COURS':
        return statutEnCours;
      case 'RESOLU':
        return statutResolu;
      case 'CLOS':
        return statutClos;
      default:
        return Colors.grey;
    }
  }

  // Couleur selon priorité
  static Color couleurPriorite(String priorite) {
    switch (priorite) {
      case 'CRITIQUE':
        return prioCritique;
      case 'HAUTE':
        return prioHaute;
      case 'NORMALE':
        return prioNormale;
      case 'BASSE':
        return prioBasse;
      default:
        return Colors.grey;
    }
  }
}
