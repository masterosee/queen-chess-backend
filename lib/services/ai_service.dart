import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  static const bool _isProduction = true;

  static String get _baseUrl {
    if (_isProduction) {
      return 'https://queen-chess-backend.onrender.com';
    } else {
      return 'http://127.0.0.1:8000';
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

  static Future<String?> getBestMove(
    String fenPosition, {
    int depth = 15,
    int skillLevel = 5,
  }) async {
    try {
      print('\n🤖 ========================================');
      print('🤖 [IA] Demande coup Stockfish');
      print('🤖 ========================================');
      print('📊 Niveau: $skillLevel (${getLevelName(skillLevel)})');
      print('🌐 Backend: $_baseUrl');

      final url = Uri.parse('$_baseUrl/api/game/ai-move/');

      print('📤 Envoi requête...');

      final timeoutDuration = Duration(seconds: skillLevel >= 4 ? 20 : 15);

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

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true && data['move'] != null) {
          final move = data['move'] as String;
          print('✅ Coup reçu: $move');
          print('🤖 ========================================\n');
          return move;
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
      final url = Uri.parse('$_baseUrl/api/health/');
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
