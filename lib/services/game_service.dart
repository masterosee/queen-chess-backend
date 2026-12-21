import 'dart:convert';
import '../config/api_config.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/api_config.dart';

class GameService {
  // ⚠️ IMPORTANT: Changer selon votre configuration
  // - Chrome/Edge: https://chessmeta.pythonanywhere.com/api/game
  // - Émulateur Android: http://10.0.2.2:8000/api/game
  // - Appareil physique: http://[IP_DE_VOTRE_PC]:8000/api/game
  static String get baseUrl => ApiConfig.gameApiUrl;

  // Timeout par défaut pour les requêtes
  static const Duration timeout = Duration(seconds: 10);

  // ═══════════════════════════════════════════════════════════════════
  // TEST DE CONNEXION
  // ═══════════════════════════════════════════════════════════════════

  /// Vérifie si le serveur Django est accessible
  /// Vérifie si le serveur Django est accessible
  static Future<bool> testConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health/')) // ✅ Route sans authentification
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        print('✅ Serveur Django en ligne !');
        return true;
      }
      print('⚠️ Serveur répond avec code ${response.statusCode}');
      return false;
    } catch (e) {
      print('❌ Erreur connexion serveur: $e');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GESTION DES PARTIES
  // ═══════════════════════════════════════════════════════════════════

  /// Crée une nouvelle partie
  /// Retourne: {game_id, player_id, color, status, fen, message}
  static Future<Map<String, dynamic>> createGame(String username,
      {int? timePerPlayer}) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/create/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username,
              if (timePerPlayer != null) 'time_per_player': timePerPlayer,
            }),
          )
          .timeout(timeout);

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Partie créée: #${data['game_id']}');
        return data;
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['error'] ?? 'Échec création partie');
      }
    } catch (e) {
      print('❌ Erreur createGame: $e');
      rethrow;
    }
  }

  /// Rejoint une partie existante
  /// Retourne: {game_id, player_id, color, host_name, status, fen, message}
  static Future<Map<String, dynamic>> joinGame(
      int gameId, String username) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/$gameId/join/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'username': username}),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Partie rejointe: #${data['game_id']}');
        return data;
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['error'] ?? 'Impossible de rejoindre');
      }
    } catch (e) {
      print('❌ Erreur joinGame: $e');
      rethrow;
    }
  }

  /// Récupère l'état actuel d'une partie
  /// Retourne: {game_id, status, fen_position, current_turn, white_player, black_player, move_count, last_move}
  static Future<Map<String, dynamic>> getGameStatus(int gameId) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/$gameId/status/'))
          .timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Partie introuvable');
      }
    } catch (e) {
      print('❌ Erreur getGameStatus: $e');
      rethrow;
    }
  }

  /// Liste toutes les parties actives
  /// Retourne: {count, games: [{game_id, status, white_player, black_player, ...}]}
  static Future<Map<String, dynamic>> listActiveGames() async {
    try {
      final response =
          await http.get(Uri.parse('$baseUrl/list/')).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Erreur récupération parties');
      }
    } catch (e) {
      print('❌ Erreur listActiveGames: $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GESTION DES COUPS
  // ═══════════════════════════════════════════════════════════════════

  /// Envoie un coup au serveur
  /// Retourne: {status, move_number, san, game_status, checkmate, check, stalemate}
  static Future<Map<String, dynamic>> sendMove({
    required int gameId,
    required String from,
    required String to,
    required String player,
    required String fen,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/$gameId/move/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'from': from,
              'to': to,
              'player': player,
              'fen': fen,
            }),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Coup envoyé: $from → $to (${data['san']})');
        return data;
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['error'] ?? 'Coup invalide');
      }
    } catch (e) {
      print('❌ Erreur sendMove: $e');
      rethrow;
    }
  }

  /// Récupère tous les coups d'une partie
  /// Retourne: {game_id, total_moves, moves: [{move_number, san, from, to, player, piece, timestamp}]}
  static Future<Map<String, dynamic>> getMoves(int gameId) async {
    try {
      final response =
          await http.get(Uri.parse('$baseUrl/$gameId/moves/')).timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Erreur récupération coups');
      }
    } catch (e) {
      print('❌ Erreur getMoves: $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // ACTIONS SPÉCIALES
  // ═══════════════════════════════════════════════════════════════════

  /// Abandonner une partie
  static Future<Map<String, dynamic>> resignGame(
      int gameId, String playerUsername) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/$gameId/resign/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'player': playerUsername}),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('🏳️ ${data['message']}');
        return data;
      } else {
        throw Exception('Erreur abandon partie');
      }
    } catch (e) {
      print('❌ Erreur resignGame: $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // STATISTIQUES JOUEURS
  // ═══════════════════════════════════════════════════════════════════

  /// Récupère les statistiques d'un joueur
  /// Retourne: {username, games_played, games_won, games_lost, games_drawn, rating, win_rate}
  static Future<Map<String, dynamic>> getPlayerStats(String username) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/players/$username/stats/'))
          .timeout(timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Joueur introuvable');
      }
    } catch (e) {
      print('❌ Erreur getPlayerStats: $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // UTILITAIRES
  // ═══════════════════════════════════════════════════════════════════

  /// Vérifie si une partie existe et est accessible
  static Future<bool> gameExists(int gameId) async {
    try {
      await getGameStatus(gameId);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Parse une erreur HTTP et retourne un message lisible
  static String parseError(dynamic error) {
    if (error is Exception) {
      return error.toString().replaceAll('Exception: ', '');
    }
    return error.toString();
  }
}
