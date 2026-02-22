import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class PollingService {
  Timer? _gameStateTimer;
  Timer? _chatTimer;
  int? _gameId;

  String? _lastFen;
  String? _lastStatus;
  String? _lastWinner;

  // ✅ FIX: Tracker par ID du dernier message au lieu du count
  int _lastMessageId = -1;

  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  bool _disposed = false;

  Stream<Map<String, dynamic>> get messages => _controller.stream;

  void startPolling(int gameId) {
    _gameId = gameId;

    _gameStateTimer?.cancel();
    _chatTimer?.cancel();

    _gameStateTimer =
        Timer.periodic(Duration(seconds: 2), (_) => _pollGameState());
    _pollGameState();

    // ✅ FIX: Polling chat plus fréquent (1.5s) pour moins de latence
    _chatTimer =
        Timer.periodic(Duration(milliseconds: 1500), (_) => _pollChat());
    _pollChat();

    print('🔄 [POLLING] Démarré pour game #$gameId');
  }

  Future<void> _pollGameState() async {
    if (_disposed || _gameId == null) return;

    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.gameApiUrl}/$_gameId/state/'))
          .timeout(Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = json.decode(res.body);

        final newFen = data['fen'] as String?;
        final newStatus = data['status'] as String?;
        final newWinner = data['winner'] as String?;

        if (newFen != null && newFen != _lastFen) {
          _lastFen = newFen;
          print('♟️ [POLLING] Nouveau coup détecté');
          _controller.add({'type': 'state', ...data});
        }

        if (newStatus != null && newStatus != _lastStatus) {
          print('🏁 [POLLING] Statut changé: $_lastStatus → $newStatus');
          _lastStatus = newStatus;

          if (newStatus == 'finished' ||
              newStatus == 'surrendered' ||
              newStatus == 'cancelled') {
            final endReason = data['end_reason'] as String?;
            final loserUsername = data['loser_username'] as String?;
            final winnerColor = newWinner ?? data['winner_color'] as String?;

            if (endReason == 'surrender' || newStatus == 'surrendered') {
              print('🏳️ [POLLING] Abandon détecté');
              _controller.add({
                'type': 'surrender',
                'loser_username': loserUsername ?? '',
                'winner_color': winnerColor ?? 'white',
              });
            } else if (endReason == 'timeout') {
              print('⏰ [POLLING] Timeout détecté');
              _controller.add({
                'type': 'timeout',
                'winner_color': winnerColor ?? 'white',
                'loser_username': loserUsername ?? '',
              });
            } else {
              print('🎯 [POLLING] Fin de partie détectée');
              _controller.add({
                'type': 'game_over',
                'status': newStatus,
                'winner': winnerColor,
                'end_reason': endReason ?? newStatus,
                ...data,
              });
            }
            _stopPolling();
          }
        }

        if (newWinner != null &&
            newWinner != _lastWinner &&
            _lastWinner == null) {
          _lastWinner = newWinner;
        }
      }
    } catch (e) {
      print('❌ [POLLING] Erreur game state: $e');
    }
  }

  void _stopPolling() {
    print('⏹️ [POLLING] Partie terminée, arrêt du polling');
    _gameStateTimer?.cancel();
    _chatTimer?.cancel();
  }

  Future<void> _pollChat() async {
    if (_disposed || _gameId == null) return;

    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.gameApiUrl}/$_gameId/messages/'))
          .timeout(Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final messages = data['messages'] as List;

        if (messages.isEmpty) return;

        // ✅ FIX: Comparer par ID du dernier message, pas par count
        // Ça évite de rater des messages si deux arrivent en même temps
        final lastId = messages.last['id'] as int? ?? -1;

        if (lastId != _lastMessageId) {
          final newCount = _lastMessageId == -1
              ? messages.length
              : messages
                  .where((m) => (m['id'] as int? ?? 0) > _lastMessageId)
                  .length;

          print('💬 [POLLING] $newCount nouveau(x) message(s) détecté(s)');

          _lastMessageId = lastId;

          // ✅ Envoyer TOUS les messages pour que le ChatWidget reconstruise proprement
          _controller.add({
            'type': 'chat_history',
            'messages': messages,
          });
        }
      } else if (res.statusCode == 404) {
        print('⚠️ [POLLING] Endpoint /messages/ introuvable');
      }
    } catch (e) {
      print('❌ [POLLING] Erreur chat: $e');
    }
  }

  Future<void> sendMove({
    required int playerId,
    required String from,
    required String to,
  }) async {
    if (_gameId == null) return;

    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.gameApiUrl}/$_gameId/move/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'player_id': playerId,
          'from': from,
          'to': to,
        }),
      );

      if (res.statusCode == 200) {
        print('✅ [POLLING] Coup envoyé: $from→$to');
        _pollGameState();
      } else {
        print('❌ [POLLING] Erreur envoi coup: ${res.statusCode}');
      }
    } catch (e) {
      print('❌ [POLLING] Erreur sendMove: $e');
    }
  }

  Future<void> sendSurrender({required int playerId}) async {
    if (_gameId == null) return;
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.gameApiUrl}/$_gameId/surrender/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'player_id': playerId}),
      );
      if (res.statusCode == 200) {
        print('✅ [POLLING] Abandon envoyé');
        await _pollGameState();
      } else {
        print('❌ [POLLING] Erreur abandon: ${res.statusCode}');
      }
    } catch (e) {
      print('❌ [POLLING] Erreur sendSurrender: $e');
    }
  }

  // ✅ FIX PRINCIPAL: Ajout du player_id dans l'envoi du message
  Future<void> sendChatMessage({
    required String username,
    required String message,
    int? playerId, // ✅ NOUVEAU PARAMÈTRE
  }) async {
    if (_gameId == null) return;

    try {
      final body = {
        'username': username,
        'message': message,
      };

      // ✅ Inclure player_id si disponible pour que Django l'associe correctement
      if (playerId != null) {
        body['player_id'] = playerId.toString();
      }

      final res = await http.post(
        Uri.parse('${ApiConfig.gameApiUrl}/$_gameId/messages/send/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      if (res.statusCode == 201) {
        print('✅ [POLLING] Message envoyé par $username (playerId: $playerId)');
        // ✅ Poll immédiat après envoi pour voir son propre message
        await _pollChat();
      } else {
        print('❌ [POLLING] Erreur envoi message: ${res.statusCode}');
        print('   Body: ${res.body}');
      }
    } catch (e) {
      print('❌ [POLLING] Erreur sendChatMessage: $e');
    }
  }

  void dispose() {
    print('🛑 [POLLING] Dispose du service');
    _disposed = true;
    _gameStateTimer?.cancel();
    _chatTimer?.cancel();
    _controller.close();
  }
}
