import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';
import '../models/ticket.dart';
import '../models/statistiques.dart';

class TicketService extends ApiService {
  // ---- Liste avec filtres + recherche ----
  Future<List<Ticket>> listerTickets({
    String? statut,
    String? priorite,
    String? typeTicket,
    String? search,
    String ordering = '-date_creation',
  }) async {
    final params = <String, String>{'ordering': ordering};
    if (statut != null) params['statut'] = statut;
    if (priorite != null) params['priorite'] = priorite;
    if (typeTicket != null) params['type_ticket'] = typeTicket;
    if (search != null && search.isNotEmpty) params['search'] = search;

    final uri = Uri.parse('${ApiService.baseUrl}/tickets/')
        .replace(queryParameters: params);
    final response = await http.get(uri, headers: await headers());
    final data = handleResponse(response);
    final results = data['results'] ?? data;
    return (results as List).map((j) => Ticket.fromJson(j)).toList();
  }

  // ---- Détail ----
  Future<Ticket> getTicket(int id) async {
    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/tickets/$id/'),
      headers: await headers(),
    );
    return Ticket.fromJson(handleResponse(response));
  }

  // ---- Créer ----
  Future<Ticket> creerTicket(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/tickets/'),
      headers: await headers(),
      body: jsonEncode(data),
    );
    return Ticket.fromJson(handleResponse(response));
  }

  // ---- Changer statut ----
  Future<Ticket> changerStatut(int id, String statut,
      {String motif = ''}) async {
    final response = await http.patch(
      Uri.parse('${ApiService.baseUrl}/tickets/$id/changer_statut/'),
      headers: await headers(),
      body: jsonEncode({'statut': statut, 'motif': motif}),
    );
    return Ticket.fromJson(handleResponse(response));
  }

  // ---- Commenter ----
  Future<void> commenter(int id, String contenu,
      {bool estInterne = false}) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/tickets/$id/commenter/'),
      headers: await headers(),
      body: jsonEncode({'contenu': contenu, 'est_interne': estInterne}),
    );
    handleResponse(response);
  }

  // ---- Assigner ----
  Future<Ticket> assigner(int ticketId, int technicienId) async {
    final response = await http.patch(
      Uri.parse('${ApiService.baseUrl}/tickets/$ticketId/assigner/'),
      headers: await headers(),
      body: jsonEncode({'technicien_id': technicienId}),
    );
    return Ticket.fromJson(handleResponse(response));
  }

  // ---- Noter ----
  Future<void> noter(int id, int note) async {
    final response = await http.patch(
      Uri.parse('${ApiService.baseUrl}/tickets/$id/noter/'),
      headers: await headers(),
      body: jsonEncode({'note': note}),
    );
    handleResponse(response);
  }

  // ---- Statistiques (admin) ----
  Future<Statistiques> getStatistiques() async {
    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/statistiques/'),
      headers: await headers(),
    );
    return Statistiques.fromJson(handleResponse(response));
  }

  Future<List<Map<String, dynamic>>> getTechniciens() async {
    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/auth/techniciens/'),
      headers: await headers(),
    );
    final data = handleResponse(response);

    // L'API peut retourner soit une liste directe soit un objet paginé
    List<dynamic> liste;
    if (data is List) {
      liste = data;
    } else if (data is Map && data.containsKey('results')) {
      liste = data['results'] as List<dynamic>;
    } else {
      liste = [];
    }

    return liste.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}
