// lib/services/auth_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class AuthService {
  // ══════════════════════════════════════════════════════════════════
  // STOCKAGE DES TOKENS
  // ══════════════════════════════════════════════════════════════════

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _usernameKey = 'username';
  static const String _emailKey = 'email';
  // ❌ SUPPRIMÉ: On ne met PLUS subscription_type en cache
  // static const String _subscriptionTypeKey = 'subscription_type';

  // ══════════════════════════════════════════════════════════════════
  // INSCRIPTION
  // ══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.registerUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'email': email,
          'password': password,
        }),
      );

      print('📝 Register response: ${response.statusCode}');

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);

        // Sauvegarder les tokens
        await _saveTokens(
          accessToken: data['tokens']['access'],
          refreshToken: data['tokens']['refresh'],
        );

        // Sauvegarder les infos utilisateur (SANS subscription)
        await _saveUserInfo(
          username: data['user']['username'],
          email: data['user']['email'],
        );

        return {
          'success': true,
          'message': data['message'] ?? 'Inscription réussie',
          'user': data['user'],
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['error'] ?? error.toString(),
        };
      }
    } catch (e) {
      print('❌ Register error: $e');
      return {
        'success': false,
        'error': 'Erreur de connexion: $e',
      };
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // CONNEXION
  // ══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.loginUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      );

      print('🔐 Login response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Sauvegarder les tokens
        await _saveTokens(
          accessToken: data['tokens']['access'],
          refreshToken: data['tokens']['refresh'],
        );

        // Sauvegarder les infos utilisateur (SANS subscription)
        await _saveUserInfo(
          username: data['user']['username'],
          email: data['user']['email'],
        );

        return {
          'success': true,
          'message': data['message'] ?? 'Connexion réussie',
          'user': data['user'],
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['error'] ?? 'Identifiants invalides',
        };
      }
    } catch (e) {
      print('❌ Login error: $e');
      return {
        'success': false,
        'error': 'Erreur de connexion: $e',
      };
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // ✅ NOUVELLE MÉTHODE: Récupérer le subscription_type FRAIS du serveur
  // ══════════════════════════════════════════════════════════════════

  Future<String> getSubscriptionType() async {
    try {
      final userInfo = await getUserInfo();
      if (userInfo != null && userInfo['subscription_type'] != null) {
        print(
            '💎 [AUTH] Subscription FRAÎCHE du serveur: ${userInfo['subscription_type']}');
        return userInfo['subscription_type'];
      }
      print('⚠️ [AUTH] Pas de subscription trouvée, retour FREE');
      return 'FREE';
    } catch (e) {
      print('❌ [AUTH] Erreur getSubscriptionType: $e');
      return 'FREE';
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // RÉCUPÉRER LES INFOS UTILISATEUR
  // ══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>?> getUserInfo() async {
    try {
      final accessToken = await getAccessToken();

      if (accessToken == null) {
        print('❌ [AUTH] Pas de token');
        return null;
      }

      print('📡 [AUTH] Appel getUserInfo...');
      print('📡 [AUTH] URL: ${ApiConfig.meUrl}');

      final response = await http.get(
        Uri.parse(ApiConfig.meUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      print('📡 [AUTH] Status: ${response.statusCode}');
      print('📡 [AUTH] Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        print('📦 [AUTH] Data complète: $data');
        print(
            '📦 [AUTH] Subscription reçue du serveur: ${data['user']['subscription_type']}');

        // ✅ Ne PAS sauvegarder subscription_type
        // On le récupère TOUJOURS frais du serveur

        return data['user'];
      } else if (response.statusCode == 401) {
        print('⚠️ [AUTH] Token expiré, refresh...');
        final refreshed = await refreshAccessToken();
        if (refreshed) {
          return await getUserInfo();
        }
      }

      return null;
    } catch (e) {
      print('❌ Get user info error: $e');
      return null;
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // REFRESH TOKEN
  // ══════════════════════════════════════════════════════════════════

  Future<bool> refreshAccessToken() async {
    try {
      final refreshToken = await getRefreshToken();

      if (refreshToken == null) {
        return false;
      }

      final response = await http.post(
        Uri.parse(ApiConfig.refreshTokenUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh': refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _saveAccessToken(data['access']);
        print('✅ Token refreshed successfully');
        return true;
      } else {
        print('❌ Token refresh failed');
        await logout();
        return false;
      }
    } catch (e) {
      print('❌ Refresh token error: $e');
      return false;
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // DÉCONNEXION
  // ══════════════════════════════════════════════════════════════════

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_emailKey);
    // Pas besoin de supprimer subscription_type car on ne le sauvegarde plus
    print('👋 Déconnecté');
  }

  // ══════════════════════════════════════════════════════════════════
  // VÉRIFIER SI CONNECTÉ
  // ══════════════════════════════════════════════════════════════════

  Future<bool> isLoggedIn() async {
    return false;
  }
  

  // ══════════════════════════════════════════════════════════════════
  // GETTERS
  // ══════════════════════════════════════════════════════════════════

  Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessTokenKey);
  }

  Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  Future<String?> getUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_usernameKey);
  }

  Future<String?> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey);
  }

  // ══════════════════════════════════════════════════════════════════
  // HELPERS PRIVÉS - ✅ MODIFIÉ: Ne sauvegarde PLUS subscription_type
  // ══════════════════════════════════════════════════════════════════

  Future<void> _saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, accessToken);
    await prefs.setString(_refreshTokenKey, refreshToken);
  }

  Future<void> _saveAccessToken(String accessToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, accessToken);
  }

  Future<void> _saveUserInfo({
    required String username,
    required String email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usernameKey, username);
    await prefs.setString(_emailKey, email);
    // ✅ Ne PLUS sauvegarder subscription_type
    print('💾 [AUTH] Infos utilisateur sauvegardées (sans subscription)');
  }

  // ══════════════════════════════════════════════════════════════════
  // REQUÊTE AVEC AUTO-REFRESH
  // ══════════════════════════════════════════════════════════════════

  Future<http.Response> authenticatedRequest({
    required String method,
    required String url,
    Map<String, dynamic>? body,
  }) async {
    final accessToken = await getAccessToken();

    if (accessToken == null) {
      throw Exception('Non authentifié');
    }

    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $accessToken',
    };

    http.Response response;

    if (method == 'GET') {
      response = await http.get(Uri.parse(url), headers: headers);
    } else if (method == 'POST') {
      response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
    } else if (method == 'PUT') {
      response = await http.put(
        Uri.parse(url),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
    } else if (method == 'DELETE') {
      response = await http.delete(Uri.parse(url), headers: headers);
    } else {
      throw Exception('Méthode HTTP non supportée');
    }

    if (response.statusCode == 401) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        return await authenticatedRequest(method: method, url: url, body: body);
      }
    }

    return response;
  }
}
