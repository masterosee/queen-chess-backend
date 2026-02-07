import 'dart:async';
import '../config/api_config.dart';
import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as chess_lib;
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../widgets/custom_chess_board.dart';
import '../widgets/chat_widget.dart';
import '../services/ai_service.dart';
import '../services/websocket_service.dart';
import '../services/profile_service.dart';
import '../screens/profile_screen.dart';

class GameScreen extends StatefulWidget {
  final int gameId;
  final int playerId;
  final String username;
  final String color;
  final bool isOnline;
  final bool vsAI;
  final String? opponentName;
  final int? timePerPlayerMinutes;
  final int? aiLevel; // ✅ AJOUT DU PARAMÈTRE

  const GameScreen({
    super.key,
    required this.gameId,
    required this.playerId,
    required this.username,
    required this.color,
    this.isOnline = false,
    this.vsAI = false,
    this.opponentName,
    this.timePerPlayerMinutes,
    this.aiLevel, // ✅ AJOUT DU PARAMÈTRE
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final chess_lib.Chess _game = chess_lib.Chess();
  String _status = 'Tour des Blancs';
  bool _isAITurn = false;
  late int _aiLevel; // ✅ CHANGEMENT: Sera initialisé dans initState
  final List<Map<String, dynamic>> _moveHistory = [];

  // WebSocket
  final WebSocketService _wsService = WebSocketService();
  bool _isConnected = true;

  // Chat
  final List<ChatMessage> _chatMessages = [];
  String? _typingUsername;
  Timer? _typingTimer;
  bool _isChatVisible = false;

  // Profil utilisateur
  final ProfileService _profileService = ProfileService();
  String? _currentUserAvatarColor;
  String? _currentUserAvatarInitials;
  String? _currentUserAvatarUrl;
  String? _displayUsername;
  String? _displayBio;

  // 🔥 Statut premium de l'utilisateur
  bool _isPremium = false;
  bool _isLoadingPremiumStatus = true;

  // Profil adversaire
  String? _opponentAvatarColor;
  String? _opponentAvatarInitials;
  String? _opponentAvatarUrl;
  String? _opponentDisplayUsername;

  // Variables pour le timer
  Timer? _timer;
  int _whiteTimeSeconds = 0;
  int _blackTimeSeconds = 0;

  // Timer pour rafraîchir le profil adversaire
  Timer? _refreshOpponentTimer;

  // Vérifier si les deux joueurs sont connectés
  bool _bothPlayersConnected = false;

  // Variable pour le username actuel (peut changer)
  String? _currentUsername;

  // Contrôle des boucles infinies
  bool _isLoadingOpponent = false;
  bool _isRefreshingOpponent = false;
  DateTime? _lastOpponentRefresh;

  // Stocker les données du jeu
  Map<String, dynamic>? _gameData;

  @override
  void initState() {
    super.initState();

    print('🎮 [GAME_SCREEN] Début initialisation jeu...');

    // Initialiser avec le username du widget
    _currentUsername = widget.username;

    // ✅ AJOUT: Initialiser le niveau IA depuis le widget ou par défaut à 1
    _aiLevel = widget.aiLevel ?? 1;
    print(
        '🎮 [DEBUG] Niveau IA initialisé: $_aiLevel (${_getLevelName(_aiLevel)})');

    // Ordre critique : TOUT en async pour s'assurer de l'ordre
    Future.microtask(() async {
      // 1. Charger le username sauvegardé
      await _loadSavedUsername();

      // 2. Charger notre profil
      await _loadUserProfile();

      // 🔥 2.5. Charger le statut premium
      if (widget.vsAI) {
        await _loadPremiumStatus();
      }

      // 3. SI EN LIGNE : Charger l'adversaire IMMÉDIATEMENT
      if (widget.isOnline && !widget.vsAI) {
        print(
            '🔥 [GAME_SCREEN] Mode en ligne détecté, chargement adversaire...');
        await _loadOpponentFromAPI();
        print('⏰ [GAME_SCREEN] Démarrage timer rafraîchissement...');
        _startOpponentRefreshTimer();
      } else {
        print(
            'ℹ️ [GAME_SCREEN] Mode ${widget.vsAI ? "IA" : "local"}, pas de chargement adversaire');
      }
    });

    _updateGameStatus();

    if (widget.vsAI) {
      AIService.initialize();
      _bothPlayersConnected = true;

      // ✅ Si le joueur est Noirs, l'IA joue en premier
      if (widget.color == 'black') {
        print('🤖 [IA] Le joueur a choisi Noirs, l\'IA va jouer en premier...');
        Future.delayed(Duration(milliseconds: 1500), () {
          if (mounted && !_game.game_over && !_isAITurn) {
            _makeAIMove();
          }
        });
      }
    }

    if (widget.isOnline) {
      print('🔌 [GAME_SCREEN] Connexion WebSocket...');
      _connectWebSocket();
    }

    // Initialiser le timer si activé
    if (widget.timePerPlayerMinutes != null) {
      _whiteTimeSeconds = widget.timePerPlayerMinutes! * 60;
      _blackTimeSeconds = widget.timePerPlayerMinutes! * 60;

      if (!widget.isOnline || widget.vsAI) {
        _startTimer();
      }
    }

    print('✅ [GAME_SCREEN] Initialisation terminée');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _typingTimer?.cancel();
    _refreshOpponentTimer?.cancel();
    _wsService.dispose();
    if (widget.vsAI) AIService.dispose();
    super.dispose();
  }

  // ===========================================================
  // 🔥 CHARGEMENT DU STATUT PREMIUM
  // ===========================================================
  Future<void> _loadPremiumStatus() async {
    print('🔒 [PREMIUM] Chargement du statut premium...');

    try {
      final usernameToCheck = _currentUsername ?? widget.username;
      final profile = await _loadCompleteProfile(usernameToCheck);

      if (profile != null && mounted) {
        final subscriptionType = profile['subscription_type'] ?? 'FREE';
        final isPremium =
            subscriptionType == 'PREMIUM' || subscriptionType == 'STUDENT';

        setState(() {
          _isPremium = isPremium;
          _isLoadingPremiumStatus = false;
        });

        print(
            '✅ [PREMIUM] Statut chargé: $subscriptionType (Premium: ${isPremium ? "OUI" : "NON"})');
      } else {
        setState(() {
          _isPremium = false;
          _isLoadingPremiumStatus = false;
        });
      }
    } catch (e) {
      print('❌ [PREMIUM] Erreur chargement statut: $e');
      setState(() {
        _isPremium = false;
        _isLoadingPremiumStatus = false;
      });
    }
  }

  // ===========================================================
  // CHARGEMENT DU USERNAME SAUVEGARDÉ
  // ===========================================================
  Future<void> _loadSavedUsername() async {
    print('📱 [GAME] Chargement username sauvegardé...');

    final savedUsername = await _profileService.getCurrentUsername();

    if (savedUsername != null && savedUsername.isNotEmpty) {
      print('✅ [GAME] Username sauvegardé trouvé: $savedUsername');

      if (savedUsername != _currentUsername) {
        setState(() {
          _currentUsername = savedUsername;
        });
      }
    } else {
      print('⚠️ [GAME] Aucun username sauvegardé');
      _currentUsername = widget.username;
    }
  }

  // ===========================================================
  // 🔥 CHARGEMENT PROFIL COMPLET DEPUIS L'API
  // ===========================================================
  Future<Map<String, dynamic>?> _loadCompleteProfile(String username) async {
    try {
      print('🔍 Chargement profil complet: $username');

      final response = await http.get(
        Uri.parse('${ApiConfig.gameApiUrl}/profiles/$username/'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 5));

      if (response.statusCode == 200) {
        final profile = json.decode(response.body);
        print('✅ Profil complet chargé: ${profile['username']}');
        return profile;
      } else {
        print('⚠️ Profil $username non trouvé (${response.statusCode})');
        return null;
      }
    } catch (e) {
      print('❌ Erreur chargement profil $username: $e');
      return null;
    }
  }

  // ===========================================================
  // CHARGEMENT DONNÉES JEU DEPUIS API - VERSION CORRIGÉE
  // ===========================================================
  Future<void> _loadGameDataFromAPI() async {
    print('📡 Chargement données jeu depuis API...');

    try {
      final url = '${ApiConfig.gameApiUrl}/${widget.gameId}/state/';
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _gameData = data;
        });

        print('✅ Données jeu chargées:');
        print('   - Status: ${data['status']}');
        print('   - Joueurs: ${data['players_count'] ?? 0}');

        final whitePlayerData = data['white_player'];
        final blackPlayerData = data['black_player'];

        if (whitePlayerData == null || blackPlayerData == null) {
          print('⏳ En attente des joueurs...');
          return;
        }

        // Déterminer qui est l'adversaire
        String? opponentUsername;

        if (widget.color == 'white') {
          opponentUsername = blackPlayerData is Map
              ? blackPlayerData['username']
              : blackPlayerData.toString();
        } else {
          opponentUsername = whitePlayerData is Map
              ? whitePlayerData['username']
              : whitePlayerData.toString();
        }

        if (opponentUsername == null || opponentUsername.isEmpty) {
          print('⏳ Adversaire pas encore identifié');
          return;
        }

        print('🎯 Adversaire détecté: $opponentUsername');

        final opponentProfile = await _loadCompleteProfile(opponentUsername);

        if (opponentProfile != null && mounted) {
          // Vérifier que ce n'est pas nous-même
          if (opponentProfile['username'] == _currentUsername ||
              opponentProfile['username'] == widget.username ||
              opponentProfile['username'] == _displayUsername) {
            print('⚠️ ERREUR: L\'adversaire est nous-même!');
            return;
          }

          print('✅ Mise à jour profil adversaire avec données complètes');

          setState(() {
            _opponentDisplayUsername = opponentProfile['username'];
            _opponentAvatarColor = opponentProfile['avatar_color'] ?? '#FF6B6B';
            _opponentAvatarInitials = opponentProfile['avatar_initials'] ??
                _profileService.generateInitials(opponentProfile['username']);
            _opponentAvatarUrl = opponentProfile['avatar_url'];
          });

          if (!_bothPlayersConnected) {
            setState(() {
              _bothPlayersConnected = true;
            });

            if (widget.timePerPlayerMinutes != null) {
              _startTimer();
            }
          }
        }
      } else {
        print('❌ Erreur API ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Erreur chargement données jeu: $e');
    }
  }

  // ===========================================================
  // CHARGEMENT ADVERSAIRE - VERSION CORRIGÉE
  // ===========================================================
  Future<void> _loadOpponentFromAPI() async {
    print('\n🚀 [LOAD_OPPONENT_API] ========== DÉMARRAGE ==========');

    if (_isLoadingOpponent) {
      print('⏸️ [LOAD_OPPONENT_API] Chargement déjà en cours');
      return;
    }

    _isLoadingOpponent = true;

    print('🎯 [LOAD_OPPONENT_API] Récupération adversaire...');

    try {
      final gameUrl = '${ApiConfig.gameApiUrl}/${widget.gameId}/state/';
      final gameResponse = await http.get(Uri.parse(gameUrl));

      if (gameResponse.statusCode == 200) {
        final gameData = json.decode(gameResponse.body);

        final whitePlayerData = gameData['white_player'];
        final blackPlayerData = gameData['black_player'];

        print('   ✅ Partie récupérée:');
        print(
            '      - white_player: ${whitePlayerData is Map ? whitePlayerData['username'] : whitePlayerData}');
        print(
            '      - black_player: ${blackPlayerData is Map ? blackPlayerData['username'] : blackPlayerData}');

        // Déterminer le username de l'adversaire
        String? opponentUsername;

        if (widget.color == 'white') {
          opponentUsername = blackPlayerData is Map
              ? blackPlayerData['username']
              : blackPlayerData?.toString();
        } else {
          opponentUsername = whitePlayerData is Map
              ? whitePlayerData['username']
              : whitePlayerData?.toString();
        }

        if (opponentUsername == null || opponentUsername.isEmpty) {
          print('   ⚠️ Adversaire pas encore connecté');
          _isLoadingOpponent = false;
          return;
        }

        print('   🎯 Adversaire identifié: $opponentUsername');

        final opponentProfile = await _loadCompleteProfile(opponentUsername);

        if (opponentProfile != null && mounted) {
          // Vérifier que ce n'est pas nous
          if (opponentProfile['username'] == _currentUsername ||
              opponentProfile['username'] == widget.username ||
              opponentProfile['username'] == _displayUsername) {
            print('   ⚠️ ERREUR: L\'adversaire est nous-même!');
            _isLoadingOpponent = false;
            return;
          }

          print('   ✅ Profil adversaire récupéré avec succès !');

          setState(() {
            _opponentDisplayUsername = opponentProfile['username'];
            _opponentAvatarColor = opponentProfile['avatar_color'] ?? '#FF6B6B';
            _opponentAvatarInitials = opponentProfile['avatar_initials'] ??
                _profileService.generateInitials(opponentProfile['username']);
            _opponentAvatarUrl = opponentProfile['avatar_url'];
          });

          _lastOpponentRefresh = DateTime.now();

          if (!_bothPlayersConnected) {
            setState(() {
              _bothPlayersConnected = true;
            });
          }
        }
      } else {
        print('   ❌ Erreur HTTP ${gameResponse.statusCode}');
      }
    } catch (e) {
      print('   ❌ Erreur lors du chargement: $e');

      if (widget.opponentName != null) {
        setState(() {
          _opponentDisplayUsername = widget.opponentName;
          _opponentAvatarColor = '#FF6B6B';
          _opponentAvatarInitials =
              _profileService.generateInitials(widget.opponentName!);
        });
      }
    } finally {
      _isLoadingOpponent = false;
      print('🏁 [LOAD_OPPONENT_API] ========== FIN ==========\n');
    }
  }

  // ===========================================================
  // RAFRAÎCHISSEMENT AUTOMATIQUE
  // ===========================================================
  void _startOpponentRefreshTimer() {
    if (!widget.isOnline || widget.vsAI) return;

    print('⏰ Démarrage timer rafraîchissement (30 secondes)');

    _refreshOpponentTimer?.cancel();

    _refreshOpponentTimer = Timer.periodic(Duration(seconds: 30), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (!widget.isOnline || widget.vsAI || !_isConnected) {
        return;
      }

      print('🔄 Rafraîchissement automatique...');
      _loadGameDataFromAPI();
    });
  }

  Future<void> _refreshOpponentProfile() async {
    if (_isRefreshingOpponent) {
      print('⏸️ Rafraîchissement déjà en cours');
      return;
    }

    if (!widget.isOnline || widget.vsAI) {
      print('⏸️ Mode hors ligne ou IA');
      return;
    }

    _isRefreshingOpponent = true;

    print('🔄 Rafraîchissement manuel...');

    try {
      await _loadGameDataFromAPI();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Données jeu rafraîchies'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Erreur rafraîchissement: $e');
    } finally {
      _isRefreshingOpponent = false;
    }
  }

  Widget _buildRefreshButton() {
    return IconButton(
      icon: _isRefreshingOpponent
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : const Icon(Icons.refresh, size: 20),
      onPressed: _isRefreshingOpponent ? null : _refreshOpponentProfile,
      tooltip: 'Rafraîchir',
    );
  }

  // ===========================================================
  // PROFIL UTILISATEUR
  // ===========================================================
  Future<void> _loadUserProfile() async {
    final usernameToLoad = _currentUsername ?? widget.username;
    print('🔄 [PROFIL] Chargement pour: $usernameToLoad');

    final profile =
        await _profileService.getUserProfile(username: usernameToLoad);

    if (profile != null && mounted) {
      setState(() {
        _currentUserAvatarColor = profile['avatar_color'] ?? '#6A11CB';
        _currentUserAvatarInitials = profile['avatar_initials'] ??
            _profileService.generateInitials(usernameToLoad);
        _currentUserAvatarUrl = profile['avatar_url'];
        _displayUsername = profile['username'] ?? usernameToLoad;
        _displayBio = profile['bio'];
      });

      print('✅ [PROFIL] Chargé avec succès');
    } else {
      setState(() {
        _currentUserAvatarColor = '#6A11CB';
        _currentUserAvatarInitials =
            _profileService.generateInitials(usernameToLoad);
        _displayUsername = usernameToLoad;
      });
      print('⚠️ [PROFIL] Non trouvé');
    }
  }

  void _loadOpponentProfile(Map<String, dynamic>? opponentData) {
    print('📥 [WS] Données adversaire reçues');

    if (opponentData != null && mounted) {
      final opponentUsername = opponentData['username'];

      if (opponentUsername == null || opponentUsername.isEmpty) {
        print('⚠️ [WS] Username adversaire vide');
        return;
      }

      if (opponentUsername == _currentUsername ||
          opponentUsername == widget.username ||
          opponentUsername == _displayUsername) {
        print('⚠️ [WS] ERREUR: Backend envoie notre propre profil!');
        return;
      }

      setState(() {
        _opponentAvatarColor = opponentData['avatar_color'] ?? '#FF6B6B';
        _opponentAvatarUrl = opponentData['avatar_url'];
        _opponentDisplayUsername = opponentUsername;

        if (opponentData['avatar_initials'] != null) {
          _opponentAvatarInitials = opponentData['avatar_initials'];
        } else if (opponentUsername.isNotEmpty) {
          _opponentAvatarInitials =
              _profileService.generateInitials(opponentUsername);
        } else {
          _opponentAvatarInitials = '??';
        }
      });

      if (!_bothPlayersConnected) {
        setState(() {
          _bothPlayersConnected = true;
        });

        if (widget.timePerPlayerMinutes != null) {
          _startTimer();
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🎮 $opponentUsername a rejoint la partie !'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }

      print('✅ [WS] Profil adversaire mis à jour');
    }
  }

  Future<void> _navigateToProfile() async {
    print('📱 [NAVIGATION] Vers le profil...');

    final newUsername = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileScreen(username: _currentUsername),
      ),
    );

    if (newUsername != null &&
        newUsername is String &&
        newUsername != _currentUsername) {
      setState(() {
        _currentUsername = newUsername;
      });
      await _profileService.saveCurrentUsername(newUsername);
      await _loadUserProfile();
    } else {
      await _loadUserProfile();
    }

    // ✅ Force le rechargement complet
    if (widget.isOnline && !widget.vsAI) {
      await _loadGameDataFromAPI();
    }

    // 🔥 Recharger le statut premium après modification du profil
    if (widget.vsAI) {
      await _loadPremiumStatus();
    }
  }

  // ===========================================================
  // WEBSOCKET
  // ===========================================================
  Future<void> _connectWebSocket() async {
    try {
      await _wsService.connect(widget.gameId, widget.playerId);

      _wsService.messages.listen((message) {
        _handleWebSocketMessage(message);
      });

      setState(() {
        _isConnected = true;
      });
    } catch (e) {
      print('❌ Erreur connexion WebSocket: $e');
      setState(() {
        _isConnected = false;
      });
    }
  }

  void _handleWebSocketMessage(Map<String, dynamic> message) {
    final type = message['type'];
    print('📨 [WS] Message reçu: $type');

    switch (type) {
      case 'state':
        _handleGameState(message);
        break;

      case 'move':
        _handleMoveReceived(message);
        break;

      case 'chat_history':
        setState(() {
          _chatMessages.clear();
          for (var msgData in message['messages']) {
            _chatMessages.add(ChatMessage.fromJson(msgData));
          }
        });
        break;

      case 'chat_message':
        setState(() {
          _chatMessages.add(ChatMessage.fromJson(message['message']));
        });
        break;

      case 'typing':
        _handleTypingIndicator(message);
        break;

      case 'surrender':
        _handleSurrenderNotification(message);
        break;

      case 'player_joined':
        if (message['opponent'] != null) {
          _loadOpponentProfile(message['opponent']);
        }
        break;

      case 'player_update':
        _loadGameDataFromAPI();
        break;

      case 'error':
        _showError(message['message']);
        break;

      case 'reconnect_needed':
        _reconnectWebSocket();
        break;

      case 'connection_failed':
        setState(() => _isConnected = false);
        _showError('Connexion perdue');
        break;
    }
  }

  void _handleGameState(Map<String, dynamic> state) {
    print('🎮 État jeu reçu');

    if (state['fen'] != null) {
      setState(() {
        _game.load(state['fen']);
        _updateGameStatus();
      });
    }

    if (state['opponent'] != null) {
      _loadOpponentProfile(state['opponent']);
    }

    _loadGameDataFromAPI();
  }

  void _handleMoveReceived(Map<String, dynamic> moveData) {
    final move = moveData['move'];
    print('♟️ Coup reçu: ${move['from']}→${move['to']}');

    final result = _game.move({
      'from': move['from'],
      'to': move['to'],
      'promotion': move['promotion'] ?? 'q',
    });

    if (result != null) {
      setState(() {
        _moveHistory.add({
          'move': '${move['from']}-${move['to']}',
          'player': move['player'],
          'timestamp': DateTime.now(),
        });
        _updateGameStatus();

        if (widget.timePerPlayerMinutes != null) {
          _startTimer();
        }
      });

      if (move['player'] != _displayUsername && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('${move['player']} a joué ${move['from']}→${move['to']}'),
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.blue,
          ),
        );
      }
    }
  }

  void _handleTypingIndicator(Map<String, dynamic> data) {
    if (data['player_id'] != widget.playerId) {
      setState(() {
        _typingUsername = data['is_typing'] ? data['username'] : null;
      });

      _typingTimer?.cancel();
      if (data['is_typing']) {
        _typingTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              _typingUsername = null;
            });
          }
        });
      }
    }
  }

  void _handleSurrenderNotification(Map<String, dynamic> data) {
    final loserUsername = data['loser_username'];
    final winnerColor = data['winner_color'];

    _timer?.cancel();

    setState(() {
      _status =
          '$loserUsername a abandonné ! ${winnerColor == 'white' ? 'Les Blancs' : 'Les Noirs'} gagnent ! 🏳️';
    });

    if (mounted) {
      _showGameOverDialog(
        '${winnerColor == 'white' ? 'Les Blancs' : 'Les Noirs'} gagnent !',
        '$loserUsername a abandonné la partie 🏳️',
      );
    }
  }

  Future<void> _reconnectWebSocket() async {
    print('🔄 Tentative de reconnexion...');
    setState(() => _isConnected = false);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      await _connectWebSocket();
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  // ===========================================================
  // TIMER
  // ===========================================================
  void _startTimer() {
    if (widget.timePerPlayerMinutes == null || !mounted) return;

    if (widget.isOnline && !_bothPlayersConnected) {
      print('⏸️ Timer en attente du 2ème joueur');
      return;
    }

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_game.game_over) {
        timer.cancel();
        return;
      }

      setState(() {
        final isWhiteTurn = _game.turn == chess_lib.Color.WHITE;

        if (isWhiteTurn) {
          _whiteTimeSeconds--;
          if (_whiteTimeSeconds <= 0) {
            _whiteTimeSeconds = 0;
            _handleTimeOut(isWhite: true);
          }
        } else {
          _blackTimeSeconds--;
          if (_blackTimeSeconds <= 0) {
            _blackTimeSeconds = 0;
            _handleTimeOut(isWhite: false);
          }
        }
      });
    });
  }

  void _handleTimeOut({required bool isWhite}) {
    _timer?.cancel();
    setState(() {
      _status = isWhite
          ? '⏰ Temps écoulé ! Les Noirs gagnent !'
          : '⏰ Temps écoulé ! Les Blancs gagnent !';
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _showGameOverDialog(
          isWhite
              ? 'Les Noirs gagnent par temps !'
              : 'Les Blancs gagnent par temps !',
          isWhite
              ? '⏰ Temps écoulé pour les Blancs'
              : '⏰ Temps écoulé pour les Noirs',
        );
      }
    });
  }

  String _formatTime(int seconds) {
    if (seconds < 0) seconds = 0;
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Color _getTimerColor(int seconds, bool isActive) {
    if (!isActive) return Colors.white70;
    if (seconds <= 10) return Colors.red;
    if (seconds <= 30) return Colors.orange;
    return Colors.white;
  }

  // ===========================================================
  // LOGIQUE DU JEU
  // ===========================================================
  void _onMove(String from, String to) {
    if (widget.isOnline && !widget.vsAI) {
      final isWhiteTurn = _game.turn == chess_lib.Color.WHITE;
      final isOurTurn = (widget.color == 'white' && isWhiteTurn) ||
          (widget.color == 'black' && !isWhiteTurn);

      if (!isOurTurn) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Ce n\'est pas votre tour !'),
            duration: Duration(seconds: 1),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    final result = _game.move({'from': from, 'to': to, 'promotion': 'q'});

    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Coup illégal !'),
          duration: Duration(milliseconds: 800),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _moveHistory.add({
      'move': '$from-$to',
      'player': _displayUsername ?? widget.username,
      'timestamp': DateTime.now(),
    });

    setState(() {
      _updateGameStatus();
    });

    if (widget.isOnline) {
      _wsService.sendMove(
        playerId: widget.playerId,
        from: from,
        to: to,
      );
    }

    if (widget.vsAI && !_game.game_over) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && !_game.game_over && !_isAITurn) {
          _makeAIMove();
        }
      });
    }
  }

  Future<void> _makeAIMove() async {
    if (_isAITurn || _game.game_over) return;

    setState(() {
      _isAITurn = true;
      _status = 'IA réfléchit...';
    });

    try {
      final aiResponse = await AIService.getBestMoves(
        _game.fen,
        skillLevel: _aiLevel,
        playerColor: widget.color,
        username: widget.username,
      );

      if (!mounted) return;

      // 🆕 VÉRIFICATION SI L'ACCÈS EST REFUSÉ (403)
      if (aiResponse == null) {
        final levelName = _getLevelName(_aiLevel);
        print('⚠️ Accès refusé à ce niveau IA: $_aiLevel ($levelName)');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🔒 Niveau "$levelName" réservé aux abonnés Premium'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );

        setState(() {
          _aiLevel = 1;
          _isAITurn = false;
        });
        return;
      }

      if (aiResponse.moves.isNotEmpty) {
        for (String moveUci in aiResponse.moves) {
          if (!mounted || _game.game_over) break;

          if (moveUci.length >= 4) {
            final from = moveUci.substring(0, 2);
            final to = moveUci.substring(2, 4);

            final result =
                _game.move({'from': from, 'to': to, 'promotion': 'q'});

            if (result != null) {
              _moveHistory.add({
                'move': '$from-$to',
                'player': 'IA (${_getLevelName(_aiLevel)})',
                'timestamp': DateTime.now(),
              });

              await Future.delayed(const Duration(milliseconds: 300));

              if (mounted) {
                setState(() {
                  _updateGameStatus();
                });
              }
            }
          }
        }

        print(
            '✅ IA a joué ${aiResponse.moves.length} coup(s): ${aiResponse.moves.join(" → ")}');
      } else {
        print('⚠️ Aucun coup IA reçu');
      }
    } catch (e) {
      print('❌ Erreur IA: $e');
    } finally {
      if (mounted) {
        setState(() => _isAITurn = false);
      }
    }
  }

  // ===========================================================
  // 🔥 FIX: CHANGEMENT DE NIVEAU IA AVEC VÉRIFICATION PREMIUM
  // ===========================================================
  void _changeAILevel(int level) {
    print(
        '🔄 [AI_LEVEL] Tentative de changement vers niveau $level (${_getLevelName(level)})');

    if (_isAITurn) {
      print('⏸️ [AI_LEVEL] IA en train de jouer, changement impossible');
      return;
    }

// 🔥 FIX: Autoriser niveaux 1-2 même pendant chargement
    if (_isLoadingPremiumStatus) {
      if (level <= 2) {
        setState(() {
          _aiLevel = level;
        });
        print('✅ [AI_LEVEL] Niveau gratuit $level autorisé pendant chargement');
        return;
      }
      print('⏳ [AI_LEVEL] Attente chargement pour niveau premium $level');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⏳ Chargement du statut premium...'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // 🔥 VÉRIFICATION: Si utilisateur gratuit et niveau > 2, bloquer
    if (!_isPremium && level > 2) {
      final levelName = _getLevelName(level);
      print(
          '🔒 [AI_LEVEL] Accès refusé au niveau $level ($levelName) - Utilisateur gratuit');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🔒 Niveau "$levelName" réservé aux abonnés Premium'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Voir Premium',
            textColor: Colors.white,
            onPressed: () {
              // TODO: Ouvrir la page Premium
            },
          ),
        ),
      );
      return;
    }

    // ✅ Changement autorisé
    setState(() {
      _aiLevel = level;
    });

    print('✅ [AI_LEVEL] Niveau IA changé à: $level (${_getLevelName(level)})');
    print('   - isPremium: $_isPremium');
    print('   - isLoadingPremiumStatus: $_isLoadingPremiumStatus');

    // Confirmation visuelle pour l'utilisateur
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Niveau changé: ${_getLevelName(level)}'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 1),
      ),
    );
  }

  String _getLevelName(int level) {
    switch (level) {
      case 1:
        return 'Débutant';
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

  void _updateGameStatus() {
    if (_game.game_over) {
      _timer?.cancel();

      if (_game.in_checkmate) {
        final winner =
            _game.turn == chess_lib.Color.WHITE ? 'Les Noirs' : 'Les Blancs';
        _status = '$winner gagnent ! 🎉';
        _showGameOverDialog('$winner gagnent !', 'Échec et mat ! ♟️');
      } else if (_game.in_draw || _game.in_stalemate) {
        _status = 'Match nul !';
        _showGameOverDialog('Match nul', 'Pat ou nulle');
      }
    } else if (_game.in_check) {
      _status = 'Échec !';
    } else {
      _status = _game.turn == chess_lib.Color.WHITE
          ? 'Tour des Blancs'
          : 'Tour des Noirs';
    }
  }

  void _showGameOverDialog(String title, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 64, color: Colors.amber),
            const SizedBox(height: 16),
            Text(message, style: const TextStyle(fontSize: 18)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Quitter'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _resetGame();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Nouvelle partie'),
          ),
        ],
      ),
    );
  }

  void _undoMove() {
    if (widget.isOnline && !widget.vsAI) {
      _showSurrenderDialog();
      return;
    }

    if (_game.history.isNotEmpty) {
      _game.undo();
      if (_moveHistory.isNotEmpty) _moveHistory.removeLast();
      setState(() {
        _updateGameStatus();
      });
    }
  }

  void _showSurrenderDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Attention',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'En mode multijoueur, annuler un coup équivaut à abandonner la partie.\n\n'
          'Voulez-vous vraiment abandonner ?',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Non, continuer'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _surrenderGame();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Oui, abandonner'),
          ),
        ],
      ),
    );
  }

  void _surrenderGame() {
    if (widget.isOnline) {
      _wsService.sendSurrender(playerId: widget.playerId);
    }

    _timer?.cancel();

    final loser = widget.color == 'white' ? 'Les Blancs' : 'Les Noirs';
    final winner = widget.color == 'white' ? 'Les Noirs' : 'Les Blancs';

    setState(() {
      _status = '$loser ont abandonné ! $winner gagnent ! 🏳️';
    });

    _showGameOverDialog(
      '$winner gagnent par abandon !',
      '$loser ont abandonné la partie 🏳️',
    );
  }

  void _resetGame() {
    if (widget.isOnline && !widget.vsAI) {
      _showNewGameWarningDialog();
      return;
    }

    _timer?.cancel();
    _game.reset();
    setState(() {
      _status = 'Tour des Blancs';
      _isAITurn = false;
      _moveHistory.clear();

      if (widget.timePerPlayerMinutes != null) {
        _whiteTimeSeconds = widget.timePerPlayerMinutes! * 60;
        _blackTimeSeconds = widget.timePerPlayerMinutes! * 60;

        if (!widget.isOnline || _bothPlayersConnected) {
          _startTimer();
        }
      }
    });
  }

  void _showNewGameWarningDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Attention',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'En mode multijoueur, demander une nouvelle partie équivaut à abandonner la partie actuelle.\n\n'
          'Voulez-vous vraiment abandonner ?',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Non, continuer'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _surrenderGame();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Oui, abandonner'),
          ),
        ],
      ),
    );
  }

  void _showMoveHistory() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text('Historique des coups',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Expanded(
                child: _moveHistory.isEmpty
                    ? const Center(child: Text('Aucun coup joué'))
                    : ListView.builder(
                        itemCount: _moveHistory.length,
                        itemBuilder: (context, index) {
                          final move = _moveHistory[index];
                          return ListTile(
                            leading: Text('${index + 1}.'),
                            title: Text(move['move']),
                            subtitle: Text(move['player']),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _sendChatMessage(String message) {
    if (widget.isOnline) {
      _wsService.sendChatMessage(
        playerId: widget.playerId,
        message: message,
      );
    }
  }

  void _toggleChat() {
    setState(() {
      _isChatVisible = !_isChatVisible;
    });
  }

  Color _parseColor(String colorHex) {
    try {
      return Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
    } catch (e) {
      return Colors.deepPurple;
    }
  }

  String? _getFullAvatarUrl(String? avatarUrl) {
    if (avatarUrl == null || avatarUrl.isEmpty) {
      return null;
    }

    if (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://')) {
      return avatarUrl;
    }

    return ApiConfig.getAvatarUrl(avatarUrl);
  }

  // ===========================================================
  // 🔥 MÉTHODE _buildPlayerInfo CORRIGÉE - AVEC GLASSMORPHISME
  // ===========================================================
  Widget _buildPlayerInfo({
    required String name,
    required String colorLabel,
    required int timeSeconds,
    required bool isActive,
    bool showAILevel = false,
    String? avatarColor,
    String? avatarInitials,
    String? avatarUrl,
    bool isOpponent = false,
  }) {
    String displayName;

    if (isOpponent) {
      if (widget.vsAI) {
        displayName = 'IA';
      } else if (!widget.isOnline) {
        displayName = widget.opponentName ?? 'Adversaire';
      } else if (!_bothPlayersConnected || _opponentDisplayUsername == null) {
        displayName = 'En attente...';
      } else {
        displayName = _opponentDisplayUsername!;
      }
    } else {
      displayName = _displayUsername ?? _currentUsername ?? widget.username;
    }

    final fullAvatarUrl = _getFullAvatarUrl(avatarUrl);
    final isWaiting = displayName == 'En attente...';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        // ✅ GLASSMORPHISME au lieu de couleur opaque
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.1),
            Colors.white.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ✅ PREMIÈRE LIGNE: Avatar + Nom + Timer (COMPACTE)
          Row(
            children: [
              // Avatar (plus petit en portrait)
              if (avatarInitials != null || fullAvatarUrl != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: _parseColor(avatarColor ?? '#6A11CB'),
                    child: fullAvatarUrl != null
                        ? ClipOval(
                            child: Image.network(
                              fullAvatarUrl,
                              fit: BoxFit.cover,
                              width: 28,
                              height: 28,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: _parseColor(avatarColor ?? '#6A11CB'),
                                  child: Center(
                                    child: Text(
                                      avatarInitials ?? '?',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Center(
                                  child: CircularProgressIndicator(
                                    value: loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                .cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                        : null,
                                    strokeWidth: 1.5,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                            Colors.white),
                                  ),
                                );
                              },
                            ),
                          )
                        : Text(
                            avatarInitials ?? '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

              // Nom et couleur (flexible pour s'adapter)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        fontStyle:
                            isWaiting ? FontStyle.italic : FontStyle.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    Text(
                      colorLabel,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),

              // Timer (plus compact)
              if (widget.timePerPlayerMinutes != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: isActive && _bothPlayersConnected
                        ? Colors.amber.withOpacity(0.3)
                        : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isActive && _bothPlayersConnected
                          ? Colors.amber
                          : Colors.white38,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _bothPlayersConnected ? Icons.timer : Icons.timer_off,
                        color: _getTimerColor(
                            timeSeconds, isActive && _bothPlayersConnected),
                        size: 12,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        _formatTime(timeSeconds),
                        style: TextStyle(
                          color: _getTimerColor(
                              timeSeconds, isActive && _bothPlayersConnected),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          // ✅ DEUXIÈME LIGNE: Dropdown IA (VERSION ULTRA-COMPACTE)
          if (showAILevel && widget.vsAI)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.purple, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.psychology,
                      color: Colors.purpleAccent,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Niv:',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: DropdownButton<int>(
                        value: _aiLevel,
                        dropdownColor: Colors.deepPurple[700],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                        underline: const SizedBox(),
                        iconEnabledColor: Colors.white,
                        iconSize: 16,
                        isDense: true,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(
                            value: 1,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('🟢 Débutant'),
                            ),
                          ),
                          const DropdownMenuItem(
                            value: 2,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('🔵 Facile'),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 3,
                            enabled: _isPremium,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '🟡 Moyen',
                                      style: TextStyle(
                                        color: _isPremium
                                            ? Colors.white
                                            : Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),
                                if (!_isPremium) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.lock,
                                      size: 12, color: Colors.grey),
                                ],
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 4,
                            enabled: _isPremium,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '🟠 Difficile',
                                      style: TextStyle(
                                        color: _isPremium
                                            ? Colors.white
                                            : Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),
                                if (!_isPremium) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.lock,
                                      size: 12, color: Colors.grey),
                                ],
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 5,
                            enabled: _isPremium,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '🔴 Expert',
                                      style: TextStyle(
                                        color: _isPremium
                                            ? Colors.white
                                            : Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),
                                if (!_isPremium) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.lock,
                                      size: 12, color: Colors.grey),
                                ],
                              ],
                            ),
                          ),
                        ],
                        onChanged: (level) {
                          if (level != null) {
                            print('📝 [DROPDOWN] Sélection niveau: $level');
                            _changeAILevel(level);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWhiteTurn = _game.turn == chess_lib.Color.WHITE;

    bool isBoardDisabled = false;

    if (widget.vsAI) {
      final isMyTurn = (widget.color == 'white' && isWhiteTurn) ||
          (widget.color == 'black' && !isWhiteTurn);

      isBoardDisabled = _isAITurn || !isMyTurn;

      print(
          '🎮 [DEBUG] color=${widget.color}, whiteTurn=$isWhiteTurn, myTurn=$isMyTurn, disabled=$isBoardDisabled');
    } else if (widget.isOnline) {
      isBoardDisabled = false;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      appBar: AppBar(
        leading: widget.isOnline
            ? Icon(
                _isConnected ? Icons.wifi : Icons.wifi_off,
                color: _isConnected ? Colors.greenAccent : Colors.redAccent,
                size: 22,
              )
            : null,
        title: Text(
          widget.vsAI
              ? 'Contre IA (${_getLevelName(_aiLevel)})'
              : widget.isOnline
                  ? 'En ligne'
                  : 'Échiquier',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        backgroundColor: Colors.deepPurple,
        elevation: 0,
        actions: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _status,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          if (widget.isOnline) ...[
            Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green, width: 2),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.chat_bubble_outline, size: 20),
                    color: Colors.white,
                    onPressed: _toggleChat,
                    tooltip: 'Chat',
                  ),
                ),
                if (_chatMessages.isNotEmpty && !_isChatVisible)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints:
                          const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        '${_chatMessages.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (widget.isOnline && !widget.vsAI)
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green, width: 2),
              ),
              child: _buildRefreshButton(),
            ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green, width: 2),
            ),
            child: IconButton(
              icon: const Icon(Icons.history, size: 20),
              color: Colors.white,
              onPressed: _moveHistory.isNotEmpty ? _showMoveHistory : null,
              tooltip: 'Historique',
            ),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green, width: 2),
            ),
            child: IconButton(
              icon: const Icon(Icons.account_circle, size: 22),
              color: Colors.white,
              onPressed: _navigateToProfile,
              tooltip: 'Mon Profil',
            ),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/game_background.png'),
            fit: BoxFit.cover,
            opacity: 0.5,
            onError: (exception, stackTrace) {
              print('Erreur chargement background: $exception');
            },
          ),
          color: const Color(0xFF1a1a2e),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLandscape = constraints.maxWidth > constraints.maxHeight;

              if (isLandscape) {
                // 🔥 MODE PAYSAGE (HORIZONTAL) - Avec glassmorphisme visible
                return Row(
                  children: [
                    // COLONNE DE GAUCHE: Infos joueurs + boutons (15%)
                    Container(
                      width: constraints.maxWidth * 0.15,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Adversaire
                          _buildPlayerInfo(
                            name: widget.opponentName ?? 'En attente...',
                            colorLabel:
                                widget.color == 'white' ? 'Noirs' : 'Blancs',
                            timeSeconds: widget.color == 'white'
                                ? _blackTimeSeconds
                                : _whiteTimeSeconds,
                            isActive: (widget.color != 'white') == isWhiteTurn,
                            showAILevel: widget.vsAI,
                            avatarColor: _opponentAvatarColor,
                            avatarInitials: _opponentAvatarInitials,
                            avatarUrl: _opponentAvatarUrl,
                            isOpponent: true,
                          ),

                          const Spacer(),

                          // Boutons d'action
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              // ✅ GLASSMORPHISME
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withOpacity(0.1),
                                  Colors.white.withOpacity(0.05),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: 36,
                                  child: ElevatedButton.icon(
                                    onPressed: _isAITurn ? null : _undoMove,
                                    icon: const Icon(Icons.undo, size: 14),
                                    label: const Text('Annuler',
                                        style: TextStyle(fontSize: 11)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blueGrey,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: double.infinity,
                                  height: 36,
                                  child: ElevatedButton.icon(
                                    onPressed: _isAITurn ? null : _resetGame,
                                    icon: const Icon(Icons.refresh, size: 14),
                                    label: const Text('Nouvelle',
                                        style: TextStyle(fontSize: 11)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.deepOrange,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Spacer(),

                          // Joueur actuel
                          _buildPlayerInfo(
                            name: widget.username,
                            colorLabel:
                                widget.color == 'white' ? 'Blancs' : 'Noirs',
                            timeSeconds: widget.color == 'white'
                                ? _whiteTimeSeconds
                                : _blackTimeSeconds,
                            isActive: (widget.color == 'white') == isWhiteTurn,
                            avatarColor: _currentUserAvatarColor,
                            avatarInitials: _currentUserAvatarInitials,
                            avatarUrl: _currentUserAvatarUrl,
                            isOpponent: false,
                          ),
                        ],
                      ),
                    ),

                    // 🔥 ÉCHIQUIER (85% - le background est visible)
                    Expanded(
                      child: Stack(
                        children: [
                          Center(
                            child: LayoutBuilder(
                              builder: (context, innerConstraints) {
                                final maxSize = innerConstraints.maxWidth >
                                        innerConstraints.maxHeight
                                    ? innerConstraints.maxHeight * 0.98
                                    : innerConstraints.maxWidth * 0.98;

                                return CustomChessBoard(
                                  game: _game,
                                  onMove: _onMove,
                                  disabled: isBoardDisabled,
                                  size: maxSize,
                                  flipped: widget.color == 'black',
                                );
                              },
                            ),
                          ),
                          if (_isChatVisible && widget.isOnline)
                            Positioned(
                              right: 0,
                              top: 0,
                              bottom: 0,
                              width: 280,
                              child: ChatWidget(
                                currentPlayerId: widget.playerId,
                                messages: _chatMessages,
                                onSendMessage: _sendChatMessage,
                                typingUsername: _typingUsername,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              } else {
                // 🔥 MODE PORTRAIT (VERTICAL) - Avec glassmorphisme visible
                return Column(
                  children: [
                    // Info adversaire
                    _buildPlayerInfo(
                      name: widget.opponentName ?? 'En attente...',
                      colorLabel: widget.color == 'white' ? 'Noirs' : 'Blancs',
                      timeSeconds: widget.color == 'white'
                          ? _blackTimeSeconds
                          : _whiteTimeSeconds,
                      isActive: (widget.color != 'white') == isWhiteTurn,
                      showAILevel: widget.vsAI,
                      avatarColor: _opponentAvatarColor,
                      avatarInitials: _opponentAvatarInitials,
                      avatarUrl: _opponentAvatarUrl,
                      isOpponent: true,
                    ),

                    // 🔥 Échiquier + Chat (le background est visible)
                    Expanded(
                      child: Stack(
                        children: [
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final size = (constraints.maxWidth <
                                              constraints.maxHeight
                                          ? constraints.maxWidth
                                          : constraints.maxHeight) *
                                      0.95;

                                  return CustomChessBoard(
                                    game: _game,
                                    onMove: _onMove,
                                    disabled: isBoardDisabled,
                                    size: size,
                                    flipped: widget.color == 'black',
                                  );
                                },
                              ),
                            ),
                          ),
                          if (_isChatVisible && widget.isOnline)
                            Positioned(
                              right: 0,
                              top: 0,
                              bottom: 0,
                              width: MediaQuery.of(context).size.width * 0.8,
                              child: ChatWidget(
                                currentPlayerId: widget.playerId,
                                messages: _chatMessages,
                                onSendMessage: _sendChatMessage,
                                typingUsername: _typingUsername,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Info joueur actuel
                    _buildPlayerInfo(
                      name: widget.username,
                      colorLabel: widget.color == 'white' ? 'Blancs' : 'Noirs',
                      timeSeconds: widget.color == 'white'
                          ? _whiteTimeSeconds
                          : _blackTimeSeconds,
                      isActive: (widget.color == 'white') == isWhiteTurn,
                      avatarColor: _currentUserAvatarColor,
                      avatarInitials: _currentUserAvatarInitials,
                      avatarUrl: _currentUserAvatarUrl,
                      isOpponent: false,
                    ),

                    // 🔥 Barre de boutons avec glassmorphisme
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        // ✅ GLASSMORPHISME
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withOpacity(0.1),
                            Colors.white.withOpacity(0.05),
                          ],
                        ),
                        border: Border(
                          top: BorderSide(
                            color: Colors.white.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton.icon(
                              onPressed: _isAITurn ? null : _undoMove,
                              icon: const Icon(Icons.undo, size: 18),
                              label: const Text('Annuler',
                                  style: TextStyle(fontSize: 12)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueGrey,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                minimumSize: const Size(0, 36),
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: _isAITurn ? null : _resetGame,
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Nouvelle',
                                  style: TextStyle(fontSize: 12)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepOrange,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                minimumSize: const Size(0, 36),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }
            },
          ),
        ),
      ),
    );
  }
}
