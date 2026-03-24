import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import '../models/user.dart';

class AuthService extends ApiService {
  Future<User> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/auth/login/'),
      headers: await headers(auth: false),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = handleResponse(response);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', data['access']);
    await prefs.setString('refresh_token', data['refresh']);
    // Récupère le profil après login
    return getProfil();
  }

  Future<User> getProfil() async {
    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/auth/profil/'),
      headers: await headers(),
    );
    final data = handleResponse(response);
    return User.fromJson(data);
  }

  Future<void> logout() async {
    // Blackliste le refresh token côté Django
    try {
      final prefs = await SharedPreferences.getInstance();
      final refresh = prefs.getString('refresh_token');
      if (refresh != null) {
        await http.post(
          Uri.parse('${ApiService.baseUrl}/auth/logout/'),
          headers: await headers(),
          body: jsonEncode({'refresh': refresh}),
        );
      }
    } catch (_) {}
    // Vide le stockage local dans tous les cas
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') != null;
  }

  Future<bool> refreshToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refresh = prefs.getString('refresh_token');
      if (refresh == null) return false;

      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/auth/refresh/'),
        headers: await headers(auth: false),
        body: jsonEncode({'refresh': refresh}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await prefs.setString('access_token', data['access']);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
