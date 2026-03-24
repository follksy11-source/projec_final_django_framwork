import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  // Linux et Web ne supportent pas les notifications locales
  static bool get _supported =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  static Future<void> init() async {
    if (!_supported || _initialized) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const macos = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: android,
      iOS: ios,
      macOS: macos,
    );

    await _plugin.initialize(settings);
    _initialized = true;
  }

  static Future<void> notifierChangementStatut({
    required int ticketId,
    required String titre,
    required String ancienStatut,
    required String nouveauStatut,
  }) async {
    if (!_supported) return; // <- silencieux sur Linux/Web
    await init();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'tickets_channel',
        'Tickets',
        channelDescription: 'Notifications de changement de statut',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      ticketId,
      'Ticket #$ticketId mis à jour',
      '$titre : $ancienStatut → $nouveauStatut',
      details,
    );
  }

  static Future<void> notifierNouveauTicket(String titre) async {
    if (!_supported) return; // <- silencieux sur Linux/Web
    await init();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'tickets_channel',
        'Tickets',
        channelDescription: 'Notifications tickets',
        importance: Importance.defaultImportance,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      0,
      'Ticket créé',
      titre,
      details,
    );
  }
}
