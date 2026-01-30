import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  static const bool _isProduction = true;

  static String get _baseUrl {
    if (_isProduction) {
      return 'https://queen-chess-backend.onrender.com';
    } else {
      return 'https://queen-chess-backend.onrender.com';
    }
  }

  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (!_isInitialized) {
      await Future.delayed(const Duration(milliseconds: 100));
      _isInitialized = true;
      print('✅ Service IA initialisé');
      print('🌐 Backend: $_baseUrl');
    }
  }

  /// Retourne TOUS les coups de l'IA jusqu'au tour du joueur
  static Future<AIResponse?> getBestMoves(
    String fenPosition, {
    int depth = 15,
    int skillLevel = 5,
    String playerColor = 'white', // ✅ NOUVEAU paramètre
    required String username, // 🆕 AJOUTEZ CETTE LIGNE
  }) async {
    try {
      print('\n🤖 ========================================');
      print('🤖 [IA] Demande coups Alpha-Beta');
      print('🤖 ========================================');
      print('📊 Niveau: $skillLevel (${getLevelName(skillLevel)})');
      print('🎮 Joueur: $playerColor'); // ✅ NOUVEAU log
      print('🌐 Backend: $_baseUrl');

      final url = Uri.parse('$_baseUrl/api/game/ai-move/');

      print('📤 Envoi requête...');

      final timeoutDuration = Duration(seconds: skillLevel >= 4 ? 30 : 20);

      final response = await http
          .post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'fen': fenPosition,
          'skill_level': skillLevel,
          'player_color': playerColor, // ✅ NOUVEAU
          'username': username, // 🆕 AJOUTEZ CETTE LIGNE
        }),
      )
          .timeout(
        timeoutDuration,
        onTimeout: () {
          print('⏱️ Timeout après ${timeoutDuration.inSeconds}s');
          throw Exception('Timeout - Le serveur est peut-être en veille');
        },
      );

      print('📊 Status: ${response.statusCode}');

      if (response.statusCode == 403) {
        final data = jsonDecode(response.body);
        print('🔒 Accès refusé: ${data['error']}');
        print(
            '💳 Upgrade requis - Abonnement actuel: ${data['current_subscription']}');

        // Retourner null avec info qu'upgrade est requis
        return null;
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // ✅ NOUVEAU FORMAT: Réception de plusieurs coups
        if (data['success'] == true && data['moves'] != null) {
          final moves = List<String>.from(data['moves']);
          final finalFen = data['final_fen'] as String?;
          final movesCount = data['moves_count'] as int? ?? moves.length;

          print('✅ Coups reçus: ${moves.join(" → ")}');
          print('📊 Nombre de coups: $movesCount');
          print('🤖 ========================================\n');

          return AIResponse(
            moves: moves,
            finalFen: finalFen,
            movesCount: movesCount,
          );
        } else if (data['error'] != null) {
          print('⚠️ Erreur backend: ${data['error']}');
          return null;
        } else {
          print('⚠️ Réponse invalide: $data');
          return null;
        }
      } else if (response.statusCode == 503) {
        print('⏳ Serveur en démarrage, réessayer...');
        return null;
      } else {
        print('❌ Erreur HTTP ${response.statusCode}');
        print('📄 Réponse: ${response.body}');
        return null;
      }
    } on http.ClientException catch (e) {
      print('❌ Erreur réseau: $e');
      print('💡 Vérifiez votre connexion internet');
      print('🤖 ========================================\n');
      return null;
    } catch (e) {
      print('❌ Erreur IA: $e');
      print('🤖 ========================================\n');
      return null;
    }
  }

  /// Ancienne méthode pour compatibilité (retourne seulement le 1er coup)
  @Deprecated('Utilisez getBestMoves() pour obtenir tous les coups')
  static Future<String?> getBestMove(
    String fenPosition, {
    int depth = 15,
    int skillLevel = 5,
  }) async {
    final response = await getBestMoves(
      fenPosition,
      skillLevel: skillLevel,
      username: 'guest',
    );
    return response?.moves.isNotEmpty == true ? response!.moves.first : null;
  }

  static Future<bool> checkBackendHealth() async {
    try {
      final url = Uri.parse('$_baseUrl/api/game/health/');
      final response = await http.get(url).timeout(
            const Duration(seconds: 5),
          );
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Backend indisponible: $e');
      return false;
    }
  }

  static String getLevelName(int skillLevel) {
    switch (skillLevel) {
      case 1:
        return 'Très Facile';
      case 2:
        return 'Facile';
      case 3:
        return 'Moyen';
      case 4:
        return 'Difficile';
      case 5:
        return 'Expert';
      default:
        return 'Moyen';
    }
  }

  static String getLevelDescription(int skillLevel) {
    switch (skillLevel) {
      case 1:
        return 'Pour les débutants - L\'IA fait des erreurs';
      case 2:
        return 'Pour les enfants 8-10 ans - L\'IA joue simplement';
      case 3:
        return 'Pour les joueurs intermédiaires - L\'IA joue bien';
      case 4:
        return 'Pour les joueurs avancés - L\'IA joue très bien';
      case 5:
        return 'Pour les experts - L\'IA est TRÈS FORTE 🔥';
      default:
        return 'Niveau standard';
    }
  }

  static bool get isAvailable => _isInitialized;
  static String get backendUrl => _baseUrl;
  static bool get isProduction => _isProduction;

  static Future<void> dispose() async {
    _isInitialized = false;
    print('🧹 Service IA nettoyé');
  }
}

/// Classe pour la réponse de l'IA avec plusieurs coups
class AIResponse {
  final List<String> moves;
  final String? finalFen;
  final int movesCount;

  AIResponse({
    required this.moves,
    this.finalFen,
    required this.movesCount,
  });
}
