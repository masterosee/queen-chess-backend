import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  static const String _baseUrl = 'https://queen-chess-backend.onrender.com';
  static bool _isInitialized = false;

  /// Initialiser le service IA
  static Future<void> initialize() async {
    if (!_isInitialized) {
      await Future.delayed(const Duration(milliseconds: 100));
      _isInitialized = true;
      print('✅ Service IA initialisé (Backend Stockfish)');
    }
  }

  /// Obtenir le meilleur coup depuis le backend
  ///
  /// [fenPosition] : Position FEN actuelle
  /// [skillLevel] : Niveau de difficulté (1-5)
  ///   - 1 = Très Facile (débutants)
  ///   - 2 = Facile (enfants 8-10 ans)
  ///   - 3 = Moyen (joueur club)
  ///   - 4 = Difficile (joueur avancé)
  ///   - 5 = Expert (INVINCIBLE) 🔥
  static Future<String?> getBestMove(
    String fenPosition, {
    int depth = 15,
    int skillLevel = 5,
  }) async {
    try {
      print('\n🤖 ========================================');
      print('🤖 [IA] Demande coup Stockfish');
      print('🤖 ========================================');
      print('📊 Niveau: $skillLevel');
      print('🎯 Position FEN: ${fenPosition.substring(0, 30)}...');

      // Appel API Backend
      final url = Uri.parse('$_baseUrl/api/game/ai-move/');

      print('🌐 URL: $url');
      print('📤 Envoi requête...');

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
        const Duration(seconds: 10),
        onTimeout: () {
          print('⏱️ Timeout après 10 secondes');
          throw Exception('Timeout lors de l\'appel IA');
        },
      );

      print('📊 Status code: ${response.statusCode}');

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
      } else {
        print('❌ Erreur HTTP ${response.statusCode}');
        print('📄 Réponse: ${response.body}');
        return null;
      }
    } on http.ClientException catch (e) {
      print('❌ Erreur réseau: $e');
      print('🤖 ========================================\n');
      return null;
    } catch (e) {
      print('❌ Erreur IA: $e');
      print('🤖 ========================================\n');
      return null;
    }
  }

  /// Obtenir la profondeur recommandée selon le niveau
  static int getDepthForLevel(int skillLevel) {
    switch (skillLevel) {
      case 1: // Très facile
        return 5;
      case 2: // Facile
        return 8;
      case 3: // Moyen
        return 12;
      case 4: // Difficile
        return 16;
      case 5: // Expert
        return 20;
      default:
        return 10;
    }
  }

  /// Obtenir le nom du niveau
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

  /// Obtenir la description du niveau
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
        return 'Pour les experts - L\'IA est INVINCIBLE 🔥';
      default:
        return 'Niveau standard';
    }
  }

  /// Vérifier si le service est disponible
  static bool get isAvailable => _isInitialized;

  /// Nettoyer les ressources
  static Future<void> dispose() async {
    _isInitialized = false;
    print('🧹 Service IA nettoyé');
  }
}
