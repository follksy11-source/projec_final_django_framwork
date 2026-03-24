import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/statistiques.dart';
import '../services/ticket_service.dart';
import 'ticket_provider.dart';

class StatsNotifier extends StateNotifier<AsyncValue<Statistiques>> {
  final TicketService _service;

  StatsNotifier(this._service) : super(const AsyncValue.loading()) {
    charger();
  }

  Future<void> charger() async {
    state = const AsyncValue.loading();
    try {
      final stats = await _service.getStatistiques();
      state = AsyncValue.data(stats);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final statsProvider =
    StateNotifierProvider<StatsNotifier, AsyncValue<Statistiques>>((ref) {
  return StatsNotifier(ref.read(ticketServiceProvider));
});
