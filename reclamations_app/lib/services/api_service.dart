import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = 'http://127.0.0.1:8000/api';

  Future<Map<String, String>> headers({bool auth = true}) async {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token != null) h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  dynamic handleResponse(http.Response response) {
    final body = utf8.decode(response.bodyBytes);
    switch (response.statusCode) {
      case 200:
      case 201:
        return body.isNotEmpty ? jsonDecode(body) : {};
      case 400:
        throw ApiException('Données invalides.', statusCode: 400);
      case 401:
        throw ApiException('Session expirée. Reconnectez-vous.',
            statusCode: 401);
      case 403:
        throw ApiException('Accès refusé.', statusCode: 403);
      case 404:
        throw ApiException('Ressource introuvable.', statusCode: 404);
      case 500:
        throw ApiException('Erreur serveur.', statusCode: 500);
      default:
        throw ApiException('Erreur (${response.statusCode}).',
            statusCode: response.statusCode);
    }
  }
}
