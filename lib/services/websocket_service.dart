// services/websocket_service.dart
import 'dart:async';
import '../config/api_config.dart';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  final _messagesController =
      StreamController<Map<String, dynamic>>.broadcast();

  // 🔥 NOUVEAUX: Gestion de l'état de connexion
  bool _isConnecting = false;
  bool _isDisposed = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 1000000;
  Timer? _reconnectTimer;
  StreamSubscription? _streamSubscription;

  int? _currentGameId;
  int? _currentPlayerId;

  Stream<Map<String, dynamic>> get messages => _messagesController.stream;

  bool get isConnected => _channel != null && !_isDisposed;

  Future<void> connect(int gameId, int playerId) async {
    // 🔥 PROTECTION: Éviter les connexions multiples
    if (_isConnecting) {
      print('⚠️ Connexion déjà en cours, abandon');
      return;
    }

    if (_isDisposed) {
      print('⚠️ Service déjà disposé, impossible de se connecter');
      return;
    }

    if (_channel != null) {
      print('⚠️ WebSocket déjà connecté');
      return;
    }

    if (_reconnectAttempts >= _maxReconnectAttempts) {
      print('❌ Nombre maximum de tentatives de reconnexion atteint');
      _messagesController.add({
        'type': 'max_reconnect_reached',
        'message': 'Impossible de se connecter au serveur'
      });
      return;
    }

    // Sauvegarder pour les reconnexions
    _currentGameId = gameId;
    _currentPlayerId = playerId;

    _isConnecting = true;
    _reconnectAttempts++;

    try {
      final wsUrl =
          ApiConfig.getGameWebSocketUrl(gameId.toString(), playerId.toString());
      print('🔌 Connexion WebSocket (tentative #$_reconnectAttempts): $wsUrl');

      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));

      // 🔥 IMPORTANT: Stocker la subscription pour pouvoir la cancel
      _streamSubscription = _channel!.stream.listen(
        (message) {
          if (_isDisposed) return;
          _reconnectAttempts = 0;

          try {
            final data = json.decode(message);
            print('📩 WebSocket reçu: ${data['type']}');
            _messagesController.add(data);
          } catch (e) {
            print('❌ Erreur décodage WebSocket: $e');
          }
        },
        onError: (error) {
          print('❌ Erreur WebSocket: $error');
          if (!_isDisposed) {
            _messagesController.add(
                {'type': 'connection_error', 'message': 'Erreur de connexion'});
          }
          _handleDisconnection();
        },
        onDone: () {
          print('🔌 WebSocket fermé');
          if (!_isDisposed) {
            _messagesController
                .add({'type': 'disconnected', 'message': 'Connexion perdue'});
          }
          _handleDisconnection();
        },
        cancelOnError: false, // 🔥 Ne pas cancel automatiquement sur erreur
      );

      _isConnecting = false;
      // (compteur remis a zero a la reception du premier message)
      print('✅ WebSocket connecté avec succès');
    } catch (e) {
      print('❌ Erreur connexion WebSocket: $e');
      _isConnecting = false;

      if (!_isDisposed) {
        _messagesController.add({
          'type': 'connection_failed',
          'message': 'Impossible de se connecter au serveur'
        });
      }

      _handleDisconnection();
    }
  }

  // 🔥 NOUVEAU: Gestion intelligente de la reconnexion
  void _handleDisconnection() {
    _cleanup();

    if (_isDisposed) {
      print('🛑 Service disposé, pas de reconnexion');
      return;
    }

    if (_reconnectAttempts >= _maxReconnectAttempts) {
      print('❌ Nombre maximum de reconnexions atteint');
      return;
    }

    // Délai exponentiel: 1s, 2s, 4s, 8s, 10s (max)
    final n = _reconnectAttempts < 1 ? 1 : _reconnectAttempts;
    final delay = Duration(
        milliseconds: n >= 5
            ? 10000
            : (1000 * (1 << (n - 1))).clamp(1000, 10000).toInt());

    print('⏳ Reconnexion dans ${delay.inSeconds}s...');

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      if (!_isDisposed && _currentGameId != null && _currentPlayerId != null) {
        connect(_currentGameId!, _currentPlayerId!);
      }
    });
  }

  // 🔥 NOUVEAU: Nettoyage de la connexion actuelle
  void _cleanup() {
    _streamSubscription?.cancel();
    _streamSubscription = null;

    _channel?.sink.close();
    _channel = null;

    _isConnecting = false;
  }

  void sendMove({
    required int playerId,
    required String from,
    required String to,
    String? promotion,
  }) {
    if (_channel == null || _isDisposed) {
      print('⚠️ WebSocket non connecté');
      return;
    }

    final message = {
      'type': 'move',
      'player_id': playerId,
      'from': from,
      'to': to,
      'promotion': promotion ?? 'q',
    };

    try {
      _channel!.sink.add(json.encode(message));
      print('📤 Coup envoyé: $from → $to');
    } catch (e) {
      print('❌ Erreur envoi message: $e');
    }
  }

  void sendChatMessage({
    required int playerId,
    required String message,
  }) {
    if (_channel == null || _isDisposed) return;

    try {
      _channel!.sink.add(json.encode({
        'type': 'chat_message',
        'player_id': playerId,
        'message': message,
      }));
    } catch (e) {
      print('❌ Erreur envoi chat: $e');
    }
  }

  void sendTypingIndicator({
    required int playerId,
    required String username,
    required bool isTyping,
  }) {
    if (_channel == null || _isDisposed) return;

    try {
      _channel!.sink.add(json.encode({
        'type': 'typing',
        'player_id': playerId,
        'username': username,
        'is_typing': isTyping,
      }));
    } catch (e) {
      print('❌ Erreur envoi typing: $e');
    }
  }

  // ✅ ABANDON
  void sendSurrender({required int playerId}) {
    if (_channel != null && !_isDisposed) {
      final message = json.encode({
        'type': 'surrender',
        'player_id': playerId,
      });

      _channel!.sink.add(message);
      print('🏳️ Abandon envoyé');
    } else {
      print('❌ Impossible d\'envoyer l\'abandon : WebSocket non connecté');
    }
  }

  // ✅ NOUVELLE PARTIE
  void requestNewGame({required int playerId}) {
    if (_channel != null && !_isDisposed) {
      final message = json.encode({
        'type': 'request_new_game',
        'player_id': playerId,
      });

      _channel!.sink.add(message);
      print('🎮 Demande de nouvelle partie envoyée');
    } else {
      print(
          '❌ Impossible de demander nouvelle partie : WebSocket non connecté');
    }
  }

  // 🔥 NOUVEAU: Déconnexion manuelle
  void disconnect() {
    print('🔌 Déconnexion manuelle WebSocket');
    _reconnectTimer?.cancel();
    _reconnectAttempts = _maxReconnectAttempts; // Empêcher la reconnexion
    _cleanup();
  }

  // 🔥 NOUVEAU: Réinitialiser pour une nouvelle connexion
  void reset() {
    disconnect();
    _reconnectAttempts = 0;
    _currentGameId = null;
    _currentPlayerId = null;
  }

  void dispose() {
    print('🧹 Dispose WebSocket Service');
    _isDisposed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cleanup();
    _messagesController.close();
  }
}
