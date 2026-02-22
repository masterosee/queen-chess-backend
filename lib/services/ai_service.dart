import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  static const bool _isProduction = true; // ✅ KOYEB

  static String get _baseUrl {
    if (_isProduction) {
      return 'https://chessmeta.pythonanywhere.com';
    } else {
      return 'https://chessmeta.pythonanywhere.com'; // ← CHANGÉ ICI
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

  /// 🆕 Retourne TOUS les coups de l'IA avec choix du moteur
  static Future<AIResponse?> getBestMoves(
    String fenPosition, {
    int depth = 15,
    int skillLevel = 5,
    String playerColor = 'white',
    required String username,
    String engineType = 'alpha-beta',
  }) async {
    try {
      print('\n🤖 ========================================');
      print('🤖 [IA] Demande coups - ${engineType.toUpperCase()}');
      print('🤖 ========================================');
      print('📊 Niveau: $skillLevel (${getLevelName(skillLevel)})');
      print('🎮 Joueur: $playerColor');
      print('👤 Username: $username');
      print('🤖 Moteur: $engineType');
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
          'player_color': playerColor,
          'username': username,
          'engine_type': engineType, // 🆕 PARAMÈTRE MOTEUR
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
        return null;
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true && data['moves'] != null) {
          final moves = List<String>.from(data['moves']);
          final finalFen = data['final_fen'] as String?;
          final movesCount = data['moves_count'] as int? ?? moves.length;
          final engine = data['engine'] as String? ?? engineType;

          print('✅ Coups reçus: ${moves.join(" → ")}');
          print('📊 Nombre de coups: $movesCount');
          print('🤖 Moteur utilisé: $engine');
          print('🤖 ========================================\n');

          return AIResponse(
            moves: moves,
            finalFen: finalFen,
            movesCount: movesCount,
            engine: engine,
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

/// 🆕 Classe pour la réponse de l'IA avec info sur le moteur
class AIResponse {
  final List<String> moves;
  final String? finalFen;
  final int movesCount;
  final String engine; // 🆕 'Alpha-Beta' ou 'Stockfish'

  AIResponse({
    required this.moves,
    this.finalFen,
    required this.movesCount,
    this.engine = 'Stockfish',
  });
}
