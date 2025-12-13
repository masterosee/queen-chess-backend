import 'package:chess/chess.dart' as chess_lib;

class AIService {
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (!_isInitialized) {
      await Future.delayed(const Duration(milliseconds: 100));
      _isInitialized = true;
      print('✅ IA initialisée');
    }
  }

  static Future<String?> getBestMove(
    String fenPosition, {
    int depth = 15,
    int skillLevel = 5,
  }) async {
    try {
      // ⏱️ Temps de réflexion réduit selon le niveau
      await Future.delayed(Duration(milliseconds: 200 + (skillLevel * 100)));

      final game = chess_lib.Chess();
      game.load(fenPosition);

      // ⚡ Utiliser verbose pour obtenir des objets avec 'from' et 'to'
      final legalMoves = game.moves({'verbose': true});
      if (legalMoves.isEmpty) return null;

      // Choisir un coup aléatoire parmi les légaux
      final randomIndex =
          DateTime.now().millisecondsSinceEpoch % legalMoves.length;
      final move = legalMoves[randomIndex] as Map;

      // Retourner au format "e2e4"
      return "${move['from']}${move['to']}";
    } catch (e) {
      print('❌ Erreur IA: $e');
      return null;
    }
  }

  static bool get isAvailable => true;

  static Future<void> dispose() async {
    _isInitialized = false;
    print('🧹 IA nettoyée');
  }
}
