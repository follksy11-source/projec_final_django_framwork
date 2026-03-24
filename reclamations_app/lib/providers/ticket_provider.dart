import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ticket.dart';
import '../services/ticket_service.dart';
import '../services/notification_service.dart';

// --- Filtres ---
class FiltresTicket {
  final String? statut;
  final String? priorite;
  final String? typeTicket;
  final String search;
  final String ordering;

  const FiltresTicket({
    this.statut,
    this.priorite,
    this.typeTicket,
    this.search = '',
    this.ordering = '-date_creation',
  });

  FiltresTicket copyWith({
    String? statut,
    String? priorite,
    String? typeTicket,
    String? search,
    String? ordering,
    bool clearStatut = false,
    bool clearPriorite = false,
    bool clearType = false,
  }) =>
      FiltresTicket(
        statut: clearStatut ? null : statut ?? this.statut,
        priorite: clearPriorite ? null : priorite ?? this.priorite,
        typeTicket: clearType ? null : typeTicket ?? this.typeTicket,
        search: search ?? this.search,
        ordering: ordering ?? this.ordering,
      );

  bool get hasFilters =>
      statut != null ||
      priorite != null ||
      typeTicket != null ||
      search.isNotEmpty;
}

// --- État de la liste ---
class TicketListState {
  final List<Ticket> tickets;
  final bool isLoading;
  final String? error;
  final FiltresTicket filtres;

  const TicketListState({
    this.tickets = const [],
    this.isLoading = false,
    this.error,
    this.filtres = const FiltresTicket(),
  });

  TicketListState copyWith({
    List<Ticket>? tickets,
    bool? isLoading,
    String? error,
    FiltresTicket? filtres,
  }) =>
      TicketListState(
        tickets: tickets ?? this.tickets,
        isLoading: isLoading ?? this.isLoading,
        error: error,
        filtres: filtres ?? this.filtres,
      );
}

class TicketListNotifier extends StateNotifier<TicketListState> {
  final TicketService _service;

  TicketListNotifier(this._service) : super(const TicketListState()) {
    charger();
  }

  Future<void> charger() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final f = state.filtres;
      final tickets = await _service.listerTickets(
        statut: f.statut,
        priorite: f.priorite,
        typeTicket: f.typeTicket,
        search: f.search.isNotEmpty ? f.search : null,
        ordering: f.ordering,
      );
      state = state.copyWith(tickets: tickets, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void appliquerFiltres(FiltresTicket filtres) {
    state = state.copyWith(filtres: filtres);
    charger();
  }

  void reinitialiserFiltres() {
    state = state.copyWith(filtres: const FiltresTicket());
    charger();
  }

  Future<void> creerTicket(Map<String, dynamic> data) async {
    await _service.creerTicket(data);
    await NotificationService.notifierNouveauTicket(data['titre']);
    await charger();
  }
}

// --- État du détail ---
class TicketDetailNotifier extends StateNotifier<AsyncValue<Ticket>> {
  final TicketService _service;
  final int _ticketId;

  TicketDetailNotifier(this._service, this._ticketId)
      : super(const AsyncValue.loading()) {
    charger();
  }

  Future<void> charger() async {
    state = const AsyncValue.loading();
    try {
      final ticket = await _service.getTicket(_ticketId);
      state = AsyncValue.data(ticket);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> changerStatut(String statut, {String motif = ''}) async {
    final ancien = state.value?.statut ?? '';
    final titre = state.value?.titre ?? '';
    try {
      final updated =
          await _service.changerStatut(_ticketId, statut, motif: motif);
      state = AsyncValue.data(updated);
      // Notification locale
      await NotificationService.notifierChangementStatut(
        ticketId: _ticketId,
        titre: titre,
        ancienStatut: ancien,
        nouveauStatut: statut,
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> commenter(String contenu, {bool estInterne = false}) async {
    await _service.commenter(_ticketId, contenu, estInterne: estInterne);
    await charger();
  }

  Future<void> assigner(int technicienId) async {
    await _service.assigner(_ticketId, technicienId);
    await charger();
  }

  Future<void> noter(int note) async {
    await _service.noter(_ticketId, note);
    await charger();
  }
}

// --- Providers ---
final ticketServiceProvider = Provider<TicketService>((ref) => TicketService());

final ticketListProvider =
    StateNotifierProvider<TicketListNotifier, TicketListState>((ref) {
  return TicketListNotifier(ref.read(ticketServiceProvider));
});

// Provider de détail — syntaxe correcte pour Riverpod 2.x
final ticketDetailProvider =
    StateNotifierProvider.family<TicketDetailNotifier, AsyncValue<Ticket>, int>(
        (ref, ticketId) {
  return TicketDetailNotifier(ref.read(ticketServiceProvider), ticketId);
});
