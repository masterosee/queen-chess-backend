import '../widgets/verre.dart';
import '../config/textes.dart';
import '../widgets/theme_menu.dart';
import 'dart:ui' as ui;
import 'dart:async';
import 'dart:ui' as ui;
import '../config/api_config.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:chess/chess.dart' as chess_lib;
import 'dart:ui' as ui;
import 'package:http/http.dart' as http;
import 'dart:ui' as ui;
import 'dart:convert';
import 'dart:ui' as ui;
import '../widgets/custom_chess_board.dart';
import 'dart:ui' as ui;
import '../widgets/game_board.dart';
import 'dart:ui' as ui;
import '../widgets/chat_widget.dart';
import 'dart:ui' as ui;
import '../services/ai_service.dart';
import 'dart:ui' as ui;
import '../services/websocket_service.dart';
import 'dart:ui' as ui;
import '../services/profile_service.dart';
import 'dart:ui' as ui;
import '../screens/profile_screen.dart';
import 'dart:ui' as ui;
import '../screens/lobby_screen.dart';
import 'dart:ui' as ui;
import 'package:provider/provider.dart';
import 'dart:ui' as ui;
import '../config/language_provider.dart';
import 'dart:ui' as ui;
import '../config/translations.dart';
import '../widgets/language_menu.dart';
import 'dart:ui' as ui;
import '../services/polling_service.dart';

class GameScreen extends StatefulWidget {
  final int gameId;
  final int playerId;
  final String username;
  final String color;
  final bool isOnline;
  final bool vsAI;
  final String? opponentName;
  final int? timePerPlayerMinutes;
  final int? aiLevel;
  final String? engineType;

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
    this.aiLevel,
    this.engineType,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final chess_lib.Chess _game = chess_lib.Chess();
  String _status = 'Tour des Blancs';
  bool _isAITurn = false;
  late int _aiLevel;
  final List<Map<String, dynamic>> _moveHistory = [];

  // WebSocket
  final WebSocketService _wsService = WebSocketService();
  final PollingService _pollingService = PollingService();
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

  // Statut premium
  bool _isPremium = false;
  bool _isLoadingPremiumStatus = true;
  bool _gameFinished = false;
  bool _premiumKnown = false;
  bool _aiRetryPending = false;
  int _aiRetryCount = 0;

  // Profil adversaire
  String? _opponentAvatarColor;
  String? _opponentAvatarInitials;
  String? _opponentAvatarUrl;
  String? _opponentDisplayUsername;

  // Timer
  Timer? _timer;
  int _whiteTimeSeconds = 0;
  int _blackTimeSeconds = 0;

  Timer? _refreshOpponentTimer;
  bool _bothPlayersConnected = false;
  String? _currentUsername;

  bool _isLoadingOpponent = false;
  bool _isRefreshingOpponent = false;
  DateTime? _lastOpponentRefresh;
  Map<String, dynamic>? _gameData;

  @override
  void initState() {
    super.initState();
    print('🎮 [GAME_SCREEN] Début initialisation jeu...');
    _currentUsername = widget.username;
    _aiLevel = widget.aiLevel ?? 1;

    Future.microtask(() async {
      await _loadSavedUsername();
      await _loadUserProfile();
      if (widget.vsAI) await _loadPremiumStatus();
      if (widget.isOnline && !widget.vsAI) {
        await _loadOpponentFromAPI();
        _startOpponentRefreshTimer();
      }
    });

    _updateGameStatus();

    if (widget.vsAI) {
      AIService.initialize();
      _bothPlayersConnected = true;
      if (widget.color == 'black') {
        Future.delayed(Duration(milliseconds: 1500), () {
          if (mounted && !_game.game_over && !_isAITurn) _makeAIMove();
        });
      }
    }

    if (widget.isOnline) _connectWebSocket();

    if (widget.timePerPlayerMinutes != null) {
      _whiteTimeSeconds = widget.timePerPlayerMinutes! * 60;
      _blackTimeSeconds = widget.timePerPlayerMinutes! * 60;
      if (!widget.isOnline || widget.vsAI) _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _typingTimer?.cancel();
    _refreshOpponentTimer?.cancel();
    _pollingService.dispose();
    _wsService.dispose();
    if (widget.vsAI) AIService.dispose();
    super.dispose();
  }

  /// Reseau coupe : on reessaie le coup de l'IA tout seul, sans changer le niveau
  void _scheduleAIRetry() {
    if (_aiRetryPending || !mounted) return;
    _aiRetryPending = true;
    _aiRetryCount++;
    final delay = Duration(seconds: _aiRetryCount < 3 ? 3 : 8);
    Future.delayed(delay, () {
      _aiRetryPending = false;
      if (!mounted || _game.game_over || _isAITurn) return;
      final whiteToMove = _game.turn == chess_lib.Color.WHITE;
      final aiToMove = (widget.color == 'white' && !whiteToMove) ||
          (widget.color == 'black' && whiteToMove);
      if (!aiToMove) return;
      _loadPremiumStatus();
      _makeAIMove();
    });
  }

  Future<void> _loadPremiumStatus() async {
    try {
      final usernameToCheck = _currentUsername ?? widget.username;
      final profile = await _loadCompleteProfile(usernameToCheck);
      if (!mounted) return;
      if (profile != null) {
        final subscriptionType = profile['subscription_type'] ?? 'FREE';
        setState(() {
          _isPremium =
              subscriptionType == 'PREMIUM' || subscriptionType == 'STUDENT';
          _premiumKnown = true;
          _isLoadingPremiumStatus = false;
        });
      } else {
        // Pas de reponse (reseau coupe ?) : on garde le dernier statut connu
        setState(() => _isLoadingPremiumStatus = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingPremiumStatus = false);
    }
  }

  Future<void> _loadSavedUsername() async {
    final savedUsername = await _profileService.getCurrentUsername();
    if (savedUsername != null &&
        savedUsername.isNotEmpty &&
        savedUsername != _currentUsername) {
      setState(() {
        _currentUsername = savedUsername;
      });
    } else {
      _currentUsername = widget.username;
    }
  }

  Future<Map<String, dynamic>?> _loadCompleteProfile(String username) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.gameApiUrl}/profiles/$username/'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 5));
      if (response.statusCode == 200) return json.decode(response.body);
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _loadGameDataFromAPI() async {
    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.gameApiUrl}/${widget.gameId}/state/'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _gameData = data;
        });
        final whitePlayerData = data['white_player'];
        final blackPlayerData = data['black_player'];
        if (whitePlayerData == null || blackPlayerData == null) return;
        String? opponentUsername = widget.color == 'white'
            ? (blackPlayerData is Map
                ? blackPlayerData['username']
                : blackPlayerData.toString())
            : (whitePlayerData is Map
                ? whitePlayerData['username']
                : whitePlayerData.toString());
        if (opponentUsername == null || opponentUsername.isEmpty) return;
        final opponentProfile = await _loadCompleteProfile(opponentUsername);
        if (opponentProfile != null && mounted) {
          if (opponentProfile['username'] == _currentUsername ||
              opponentProfile['username'] == widget.username) return;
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
            if (widget.timePerPlayerMinutes != null) _startTimer();
          }
        }
      }
    } catch (e) {
      print('❌ Erreur chargement données jeu: $e');
    }
  }

  Future<void> _loadOpponentFromAPI() async {
    if (_isLoadingOpponent) return;
    _isLoadingOpponent = true;
    try {
      final gameResponse = await http
          .get(Uri.parse('${ApiConfig.gameApiUrl}/${widget.gameId}/state/'));
      if (gameResponse.statusCode == 200) {
        final gameData = json.decode(gameResponse.body);
        final whitePlayerData = gameData['white_player'];
        final blackPlayerData = gameData['black_player'];
        String? opponentUsername = widget.color == 'white'
            ? (blackPlayerData is Map
                ? blackPlayerData['username']
                : blackPlayerData?.toString())
            : (whitePlayerData is Map
                ? whitePlayerData['username']
                : whitePlayerData?.toString());
        if (opponentUsername == null || opponentUsername.isEmpty) {
          _isLoadingOpponent = false;
          return;
        }
        final opponentProfile = await _loadCompleteProfile(opponentUsername);
        if (opponentProfile != null && mounted) {
          if (opponentProfile['username'] == _currentUsername ||
              opponentProfile['username'] == widget.username) {
            _isLoadingOpponent = false;
            return;
          }
          setState(() {
            _opponentDisplayUsername = opponentProfile['username'];
            _opponentAvatarColor = opponentProfile['avatar_color'] ?? '#FF6B6B';
            _opponentAvatarInitials = opponentProfile['avatar_initials'] ??
                _profileService.generateInitials(opponentProfile['username']);
            _opponentAvatarUrl = opponentProfile['avatar_url'];
          });
          _lastOpponentRefresh = DateTime.now();
          if (!_bothPlayersConnected)
            setState(() {
              _bothPlayersConnected = true;
            });
        }
      }
    } catch (e) {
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
    }
  }

  void _startOpponentRefreshTimer() {
    if (!widget.isOnline || widget.vsAI) return;
    _refreshOpponentTimer?.cancel();
    _refreshOpponentTimer = Timer.periodic(Duration(seconds: 30), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!widget.isOnline || widget.vsAI || !_isConnected) return;
      _loadGameDataFromAPI();
    });
  }

  Future<void> _refreshOpponentProfile() async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    if (_isRefreshingOpponent || !widget.isOnline || widget.vsAI) return;
    _isRefreshingOpponent = true;
    try {
      await _loadGameDataFromAPI();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppTranslations.get('data_refreshed', lang)),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      print('❌ Erreur rafraîchissement: $e');
    } finally {
      _isRefreshingOpponent = false;
    }
  }

  Widget _buildRefreshButton() {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    return IconButton(
      icon: _isRefreshingOpponent
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
          : const Icon(Icons.refresh, size: 20),
      onPressed: _isRefreshingOpponent ? null : _refreshOpponentProfile,
      tooltip: AppTranslations.get('refresh', lang),
    );
  }

  Future<void> _loadUserProfile() async {
    final usernameToLoad = _currentUsername ?? widget.username;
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
    } else {
      setState(() {
        _currentUserAvatarColor = '#6A11CB';
        _currentUserAvatarInitials =
            _profileService.generateInitials(usernameToLoad);
        _displayUsername = usernameToLoad;
      });
    }
  }

  void _loadOpponentProfile(Map<String, dynamic>? opponentData) {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    if (opponentData != null && mounted) {
      final opponentUsername = opponentData['username'];
      if (opponentUsername == null || opponentUsername.isEmpty) return;
      if (opponentUsername == _currentUsername ||
          opponentUsername == widget.username ||
          opponentUsername == _displayUsername) return;
      setState(() {
        _opponentAvatarColor = opponentData['avatar_color'] ?? '#FF6B6B';
        _opponentAvatarUrl = opponentData['avatar_url'];
        _opponentDisplayUsername = opponentUsername;
        _opponentAvatarInitials = opponentData['avatar_initials'] ??
            (opponentUsername.isNotEmpty
                ? _profileService.generateInitials(opponentUsername)
                : '??');
      });
      if (!_bothPlayersConnected) {
        setState(() {
          _bothPlayersConnected = true;
        });
        if (widget.timePerPlayerMinutes != null) _startTimer();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                '🎮 $opponentUsername ${AppTranslations.get('joined_game', lang)} !'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ));
        }
      }
    }
  }

  Future<void> _navigateToProfile() async {
    final newUsername = await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => ProfileScreen(username: _currentUsername)),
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
    if (widget.isOnline && !widget.vsAI) await _loadGameDataFromAPI();
    if (widget.vsAI) await _loadPremiumStatus();
  }

  Future<void> _connectWebSocket() async {
    if (ApiConfig.isProduction) {
      _pollingService.startPolling(widget.gameId);
      _pollingService.messages.listen((message) {
        _handleWebSocketMessage(message);
      });
      setState(() => _isConnected = true);
    } else {
      try {
        await _wsService.connect(widget.gameId, widget.playerId);
        _wsService.messages.listen((message) {
          _handleWebSocketMessage(message);
        });
        setState(() => _isConnected = true);
      } catch (e) {
        setState(() => _isConnected = false);
      }
    }
  }

  void _handleWebSocketMessage(Map<String, dynamic> message) {
    final type = message['type'];
    switch (type) {
      case 'state':
        if (!_isConnected && mounted) setState(() => _isConnected = true);
        _handleGameState(message);
        break;
      case 'move':
        _handleMoveReceived(message);
        break;
      case 'chat_history':
        setState(() {
          _chatMessages.clear();
          for (var msgData in message['messages'])
            _chatMessages.add(ChatMessage.fromJson(msgData));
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
        if (message['opponent'] != null)
          _loadOpponentProfile(message['opponent']);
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
      case 'disconnected':
      case 'connection_error':
        if (mounted) setState(() => _isConnected = false);
        break;
    }
  }

  void _handleGameState(Map<String, dynamic> state) {
    if (state['fen'] != null)
      setState(() {
        _game.load(state['fen']);
        _updateGameStatus();
      });
    if (state['opponent'] != null) _loadOpponentProfile(state['opponent']);
    _loadGameDataFromAPI();
  }

  void _handleMoveReceived(Map<String, dynamic> moveData) {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    final move = moveData['move'];
    final result = _game.move({
      'from': move['from'],
      'to': move['to'],
      'promotion': move['promotion'] ?? 'q'
    });
    if (result != null) {
      setState(() {
        _moveHistory.add({
          'move': '${move['from']}-${move['to']}',
          'player': move['player'],
          'timestamp': DateTime.now()
        });
        _updateGameStatus();
        if (widget.timePerPlayerMinutes != null) _startTimer();
      });
      if (move['player'] != _displayUsername && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '${move['player']} ${AppTranslations.get('played', lang)} ${move['from']}→${move['to']}'),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.blue,
        ));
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
          if (mounted)
            setState(() {
              _typingUsername = null;
            });
        });
      }
    }
  }

  void _handleSurrenderNotification(Map<String, dynamic> data) {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    final loserUsername = data['loser_username'];
    final winnerColor = data['winner_color'];
    _timer?.cancel();
    final winnerText = winnerColor == 'white'
        ? AppTranslations.get('whites', lang)
        : AppTranslations.get('blacks', lang);
    setState(() {
      _status =
          '$loserUsername ${AppTranslations.get('surrendered', lang)} ! $winnerText ${AppTranslations.get('win', lang)} ! 🏳️';
    });
    if (mounted)
      _showGameOverDialog('$winnerText ${AppTranslations.get('win', lang)} !',
          '$loserUsername ${AppTranslations.get('surrendered_game', lang)} 🏳️');
  }

  Future<void> _reconnectWebSocket() async {
    setState(() => _isConnected = false);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) await _connectWebSocket();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red));
  }

  void _startTimer() {
    if (widget.timePerPlayerMinutes == null || !mounted) return;
    if (widget.isOnline && !_bothPlayersConnected) return;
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
    if (_gameFinished) return;
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    _timer?.cancel();
    final winnerText = isWhite
        ? AppTranslations.get('blacks', lang)
        : AppTranslations.get('whites', lang);
    setState(() {
      _status =
          '⏰ ${AppTranslations.get('time_up', lang)} ! $winnerText ${AppTranslations.get('win', lang)} !';
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        final loserText = isWhite
            ? AppTranslations.get('whites', lang)
            : AppTranslations.get('blacks', lang);
        _showGameOverDialog(
            '$winnerText ${AppTranslations.get('win_by_time', lang)} !',
            '⏰ ${AppTranslations.get('time_up_for', lang)} $loserText');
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

  void _onMove(String from, String to) {
    if (_isPromotionMove(from, to)) {
      _askPromotion(_game.turn == chess_lib.Color.WHITE).then((p) {
        if (p != null && mounted) _applyMove(from, to, p);
      });
      return;
    }
    _applyMove(from, to);
  }

  /// Vrai quand un pion atteint la derniere rangee par un coup legal.
  bool _isPromotionMove(String from, String to) {
    try {
      final piece = _game.get(from);
      if (piece == null || piece.type != chess_lib.PieceType.PAWN) return false;
      final rank = to.substring(1);
      final last = (piece.color == chess_lib.Color.WHITE && rank == '8') ||
          (piece.color == chess_lib.Color.BLACK && rank == '1');
      if (!last) return false;
      final dynamic res = _game.moves({'square': from, 'verbose': true});
      if (res is Iterable) {
        for (final m in res) {
          if (m is Map && m['to'] == to) return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Boite de choix : Dame, Tour, Fou ou Cavalier. Null = coup annule.
  Future<String?> _askPromotion(bool white) {
    final c = white ? 'w' : 'b';
    const pieces = [['q', 'Q'], ['r', 'R'], ['b', 'B'], ['n', 'N']];
    return showDialog<String>(
      context: context,
      builder: (ctx) => Verre(child: AlertDialog(
        backgroundColor: couleurVerre,
        surfaceTintColor: Colors.transparent,
        shape: formeVerre,
        content: Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final p in pieces)
              InkWell(
                onTap: () => Navigator.pop(ctx, p[0]),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 64,
                  height: 64,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB58863),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF28CC0F), width: 1.5),
                  ),
                  child: Image.asset('assets/pieces/$c${p[1]}.png', fit: BoxFit.contain),
                ),
              ),
          ],
        ),
      )),
    );
  }

  void _applyMove(String from, String to, [String promotion = 'q']) {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    if (widget.isOnline && !widget.vsAI) {
      final isWhiteTurn = _game.turn == chess_lib.Color.WHITE;
      final isOurTurn = (widget.color == 'white' && isWhiteTurn) ||
          (widget.color == 'black' && !isWhiteTurn);
      if (!isOurTurn) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('⚠️ ${AppTranslations.get('not_your_turn', lang)} !'),
          duration: Duration(seconds: 1),
          backgroundColor: Colors.orange,
        ));
        return;
      }
    }
    final result = _game.move({'from': from, 'to': to, 'promotion': promotion});
    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('❌ ${AppTranslations.get('illegal_move', lang)} !'),
        duration: Duration(milliseconds: 800),
        backgroundColor: Colors.red,
      ));
      return;
    }
    _moveHistory.add({
      'move': '$from-$to',
      'player': _displayUsername ?? widget.username,
      'timestamp': DateTime.now()
    });
    setState(() {
      _updateGameStatus();
    });
    if (widget.isOnline) {
      if (ApiConfig.isProduction)
        _pollingService.sendMove(playerId: widget.playerId, from: from, to: to, promotion: promotion);
      else
        _wsService.sendMove(playerId: widget.playerId, from: from, to: to, promotion: promotion);
    }
    if (widget.vsAI && !_game.game_over) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && !_game.game_over && !_isAITurn) _makeAIMove();
      });
    }
  }

  Future<void> _makeAIMove() async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    if (_isAITurn || _game.game_over) return;
    setState(() {
      _isAITurn = true;
      _status = AppTranslations.get('ai_thinking', lang);
    });
    try {
      final aiResponse = await AIService.getBestMoves(
        _game.fen,
        skillLevel: _aiLevel,
        playerColor: widget.color,
        username: widget.username,
        engineType: widget.engineType ?? 'stockfish',
      );
      if (!mounted) return;
      if (aiResponse == null) {
        final restricted = _premiumKnown && !_isPremium && _aiLevel > 2;
        if (restricted) {
          final levelName = _getLevelName(_aiLevel);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                '\u{1F512} ${AppTranslations.get('level_premium_only', lang)} "$levelName"'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
            action: SnackBarAction(
                label: 'OK', textColor: Colors.white, onPressed: () {}),
          ));
          setState(() {
            _aiLevel = 1;
            _isAITurn = false;
          });
          return;
        }
        // Probleme reseau : on garde le niveau et on reessaie tout seul
        setState(() {
          _status = 'Reconnexion\u2026  |  Reconnecting\u2026';
        });
        _scheduleAIRetry();
        return;
      }
      _aiRetryCount = 0;
      if (aiResponse.moves.isNotEmpty) {
        for (String moveUci in aiResponse.moves) {
          if (!mounted || _game.game_over) break;
          if (moveUci.length >= 4) {
            final from = moveUci.substring(0, 2);
            final to = moveUci.substring(2, 4);
            final result =
                _game.move({'from': from, 'to': to, 'promotion': (moveUci.length >= 5 ? moveUci.substring(4, 5) : 'q')});
            if (result != null) {
              _moveHistory.add({
                'move': '$from-$to',
                'player': 'IA (${_getLevelName(_aiLevel)})',
                'timestamp': DateTime.now()
              });
              await Future.delayed(const Duration(milliseconds: 300));
              if (mounted)
                setState(() {
                  _updateGameStatus();
                });
            }
          }
        }
      }
    } catch (e) {
      print('❌ Erreur IA: $e');
      _scheduleAIRetry();
    } finally {
      if (mounted) setState(() => _isAITurn = false);
    }
  }

  void _changeAILevel(int level) {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    if (_isAITurn) return;
    if (_isLoadingPremiumStatus) {
      if (level <= 2) {
        setState(() {
          _aiLevel = level;
        });
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '⏳ ${AppTranslations.get('loading_premium_status', lang)}...'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 2)));
      return;
    }
    if (!_isPremium && level > 2) {
      final levelName = _getLevelName(level);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '🔒 ${AppTranslations.get('level_premium_only', lang)} "$levelName"'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
        action: SnackBarAction(
            label: AppTranslations.get('see_premium', lang),
            textColor: Colors.white,
            onPressed: () {}),
      ));
      return;
    }
    setState(() {
      _aiLevel = level;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
          '✅ ${AppTranslations.get('level_changed', lang)}: ${_getLevelName(level)}'),
      backgroundColor: Colors.green,
      duration: Duration(seconds: 1),
    ));
  }

  String _getLevelName(int level) {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    switch (level) {
      case 1:
        return AppTranslations.get('beginner', lang);
      case 2:
        return AppTranslations.get('easy', lang);
      case 3:
        return AppTranslations.get('medium', lang);
      case 4:
        return AppTranslations.get('hard', lang);
      case 5:
        return AppTranslations.get('expert', lang);
      default:
        return '${tx('Niveau')} $level';
    }
  }

  void _updateGameStatus() {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    if (_game.game_over) {
      _timer?.cancel();
      if (_game.in_checkmate) {
        final winner = _game.turn == chess_lib.Color.WHITE
            ? AppTranslations.get('blacks', lang)
            : AppTranslations.get('whites', lang);
        _status = '$winner ${AppTranslations.get('win', lang)} ! 🎉';
        _showGameOverDialog('$winner ${AppTranslations.get('win', lang)} !',
            AppTranslations.get('checkmate', lang));
      } else if (_game.in_draw || _game.in_stalemate) {
        _status = AppTranslations.get('draw', lang);
        _showGameOverDialog(AppTranslations.get('draw', lang), tx('Pat ou nulle'));
      }
    } else if (_game.in_check) {
      _status = AppTranslations.get('check', lang);
    } else {
      _status = _game.turn == chess_lib.Color.WHITE
          ? AppTranslations.get('white_turn', lang)
          : AppTranslations.get('black_turn', lang);
    }
  }

  void _showGameOverDialog(String title, String message) {
    if (_gameFinished) return;
    _gameFinished = true;
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    showDialog(
      barrierColor: Colors.transparent,
      context: context,
      barrierDismissible: false,
      builder: (context) => Deplacable(child: Verre(flou: false, child: AlertDialog(
        backgroundColor: couleurVerre,
        surfaceTintColor: Colors.transparent,
        shape: formeVerre,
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
              Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          LobbyScreen(username: widget.username)));
            },
            child: Text(AppTranslations.get('quit', lang)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.isOnline && !widget.vsAI) {
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (context) =>
                            LobbyScreen(username: widget.username)));
              } else {
                _resetGame();
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white),
            child: Text(AppTranslations.get('new_game', lang)),
          ),
        ],
      ))),
    );
  }

  void _undoMove() {
    if (widget.isOnline && !widget.vsAI) {
      _showSurrenderDialog();
      return;
    }
    if (_game.history.isNotEmpty) {
      _game.undo();
      _gameFinished = false;
      if (_moveHistory.isNotEmpty) _moveHistory.removeLast();
      setState(() {
        _updateGameStatus();
      });
    }
  }

  void _showSurrenderDialog() {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    showDialog(
      context: context,
      builder: (context) => Verre(child: AlertDialog(
        backgroundColor: couleurVerre,
        surfaceTintColor: Colors.transparent,
        shape: formeVerre,
        title: Text('⚠️ ${AppTranslations.get('warning', lang)}',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(AppTranslations.get('surrender_warning', lang),
            style: TextStyle(fontSize: 16)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppTranslations.get('no_continue', lang))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _surrenderGame();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: Text(AppTranslations.get('yes_surrender', lang)),
          ),
        ],
      )),
    );
  }

  void _quitterPartie() {
    void retourLobby() => Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (context) => LobbyScreen(username: widget.username)));

    // Partie finie ou adversaire pas encore arrivé : retour direct
    if (_gameFinished || !_bothPlayersConnected) {
      _timer?.cancel();
      retourLobby();
      return;
    }
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    showDialog(
      context: context,
      builder: (dialogContext) => Verre(child: AlertDialog(
        backgroundColor: couleurVerre,
        surfaceTintColor: Colors.transparent,
        shape: formeVerre,
        title: Text('⚠️ ${AppTranslations.get('warning', lang)}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(AppTranslations.get('surrender_warning', lang),
            style: const TextStyle(fontSize: 16)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppTranslations.get('no_continue', lang))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (!_gameFinished) {
                // prévient l'adversaire : la partie est abandonnée
                if (ApiConfig.isProduction) {
                  _pollingService.sendSurrender(playerId: widget.playerId);
                } else {
                  _wsService.sendSurrender(playerId: widget.playerId);
                }
              }
              _timer?.cancel();
              retourLobby();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: Text(AppTranslations.get('yes_surrender', lang)),
          ),
        ],
      )),
    );
  }

  void _surrenderGame() {
    if (_gameFinished) return;
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    if (widget.isOnline) {
      if (ApiConfig.isProduction)
        _pollingService.sendSurrender(playerId: widget.playerId);
      else
        _wsService.sendSurrender(playerId: widget.playerId);
    }
    _timer?.cancel();
    final loser = widget.color == 'white'
        ? AppTranslations.get('whites', lang)
        : AppTranslations.get('blacks', lang);
    final winner = widget.color == 'white'
        ? AppTranslations.get('blacks', lang)
        : AppTranslations.get('whites', lang);
    setState(() {
      _status =
          '$loser ${AppTranslations.get('surrendered', lang)} ! $winner ${AppTranslations.get('win', lang)} ! 🏳️';
    });
    _showGameOverDialog(
        '$winner ${AppTranslations.get('win_by_surrender', lang)} !',
        '$loser ${AppTranslations.get('surrendered_game', lang)} 🏳️');
  }

  void _resetGame() {
    if (widget.isOnline && !widget.vsAI) {
      if (_gameFinished) {
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => LobbyScreen(username: widget.username)));
      } else {
        _showNewGameWarningDialog();
      }
      return;
    }
    _gameFinished = false;
    _timer?.cancel();
    _game.reset();
    setState(() {
      final lang =
          Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
      _status = AppTranslations.get('white_turn', lang);
      _isAITurn = false;
      _moveHistory.clear();
      if (widget.timePerPlayerMinutes != null) {
        _whiteTimeSeconds = widget.timePerPlayerMinutes! * 60;
        _blackTimeSeconds = widget.timePerPlayerMinutes! * 60;
        if (!widget.isOnline || _bothPlayersConnected) _startTimer();
      }
    });
    if (widget.vsAI && widget.color == 'black') {
      Future.delayed(Duration(milliseconds: 1500), () {
        if (mounted && !_game.game_over && !_isAITurn) _makeAIMove();
      });
    }
  }

  void _showNewGameWarningDialog() {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    showDialog(
      context: context,
      builder: (context) => Verre(child: AlertDialog(
        backgroundColor: couleurVerre,
        surfaceTintColor: Colors.transparent,
        shape: formeVerre,
        title: Text('⚠️ ${AppTranslations.get('warning', lang)}',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(AppTranslations.get('new_game_warning', lang),
            style: TextStyle(fontSize: 16)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppTranslations.get('no_continue', lang))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _surrenderGame();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: Text(AppTranslations.get('yes_surrender', lang)),
          ),
        ],
      )),
    );
  }

  void _showMoveHistory() {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(AppTranslations.get('history', lang),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Expanded(
              child: _moveHistory.isEmpty
                  ? Center(child: Text(AppTranslations.get('no_moves', lang)))
                  : ListView.builder(
                      itemCount: _moveHistory.length,
                      itemBuilder: (context, index) {
                        final move = _moveHistory[index];
                        return ListTile(
                            leading: Text('${index + 1}.'),
                            title: Text(move['move']),
                            subtitle: Text(move['player']));
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendChatMessage(String message) async {
    if (widget.isOnline) {
      if (ApiConfig.isProduction) {
        await _pollingService.sendChatMessage(
            username: _displayUsername ?? _currentUsername ?? widget.username,
            message: message,
            playerId: widget.playerId);
      } else {
        _wsService.sendChatMessage(playerId: widget.playerId, message: message);
      }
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
    if (avatarUrl == null || avatarUrl.isEmpty) return null;
    if (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://'))
      return avatarUrl;
    return ApiConfig.getAvatarUrl(avatarUrl);
  }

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
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    String displayName;
    if (isOpponent) {
      if (widget.vsAI)
        displayName = 'IA';
      else if (!widget.isOnline)
        displayName =
            widget.opponentName ?? AppTranslations.get('opponent', lang);
      else if (!_bothPlayersConnected || _opponentDisplayUsername == null)
        displayName = AppTranslations.get('waiting', lang);
      else
        displayName = _opponentDisplayUsername!;
    } else {
      displayName = _displayUsername ?? _currentUsername ?? widget.username;
    }

    final fullAvatarUrl = _getFullAvatarUrl(avatarUrl);
    final isWaiting = displayName == AppTranslations.get('waiting', lang);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.1),
            Colors.white.withOpacity(0.05)
          ],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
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
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                color: _parseColor(avatarColor ?? '#6A11CB'),
                                child: Center(
                                    child: Text(avatarInitials ?? '?',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold))),
                              ),
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Center(
                                    child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes !=
                                          null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                      : null,
                                  strokeWidth: 1.5,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                          Colors.white),
                                ));
                              },
                            ),
                          )
                        : Text(avatarInitials ?? '?',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold)),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(displayName,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            fontStyle: isWaiting
                                ? FontStyle.italic
                                : FontStyle.normal),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1),
                    Text(colorLabel,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.7), fontSize: 9)),
                  ],
                ),
              ),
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
                        width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                          _bothPlayersConnected ? Icons.timer : Icons.timer_off,
                          color: _getTimerColor(
                              timeSeconds, isActive && _bothPlayersConnected),
                          size: 12),
                      const SizedBox(width: 3),
                      Text(_formatTime(timeSeconds),
                          style: TextStyle(
                              color: _getTimerColor(timeSeconds,
                                  isActive && _bothPlayersConnected),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace')),
                    ],
                  ),
                ),
            ],
          ),
          if (showAILevel && widget.vsAI)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: couleurVerre,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Color(0x6639FF14), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.psychology,
                        color: Color(0xFF28CC0F), size: 14),
                    const SizedBox(width: 4),
                    Text(AppTranslations.get('level_short', lang),
                        style: TextStyle(
                            color: Color(0xCC28CC0F),
                            fontSize: 10,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: DropdownButton<int>(
                        value: _aiLevel,
                        dropdownColor: Color(0xF21B1C1F),
                        borderRadius: BorderRadius.circular(16),
                        style: const TextStyle(
                            color: Color(0xFF28CC0F),
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                        underline: const SizedBox(),
                        iconEnabledColor: Color(0xFF28CC0F),
                        iconSize: 16,
                        isDense: true,
                        isExpanded: true,
                        items: [
                          DropdownMenuItem(
                              value: 1,
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                      '🟢 ${AppTranslations.get('beginner', lang)}'))),
                          DropdownMenuItem(
                              value: 2,
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                      '🔵 ${AppTranslations.get('easy', lang)}'))),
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
                                                '🟡 ${AppTranslations.get('medium', lang)}',
                                                style: TextStyle(
                                                    color: _isPremium
                                                        ? Color(0xFF28CC0F)
                                                        : Colors.grey)))),
                                    if (!_isPremium) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.lock,
                                          size: 12, color: Colors.grey)
                                    ]
                                  ])),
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
                                                '🟠 ${AppTranslations.get('hard', lang)}',
                                                style: TextStyle(
                                                    color: _isPremium
                                                        ? Color(0xFF28CC0F)
                                                        : Colors.grey)))),
                                    if (!_isPremium) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.lock,
                                          size: 12, color: Colors.grey)
                                    ]
                                  ])),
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
                                                '🔴 ${AppTranslations.get('expert', lang)}',
                                                style: TextStyle(
                                                    color: _isPremium
                                                        ? Color(0xFF28CC0F)
                                                        : Colors.grey)))),
                                    if (!_isPremium) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.lock,
                                          size: 12, color: Colors.grey)
                                    ]
                                  ])),
                        ],
                        onChanged: (level) {
                          if (level != null) _changeAILevel(level);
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

  // ─── LOGO + CRÉDIT ───────────────────────────────────────────────────────────

  /// Logo depuis assets/images/logo.png
  Widget _buildLogo({double size = 32}) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Icon(
          Icons.sports_esports,
          color: Colors.white,
          size: size * 0.8,
        ),
      ),
    );
  }

  /// Mention "Créé par OSSINY BERNARD" stylisée
  Widget _buildCredit() {
    return Column(mainAxisSize: MainAxisSize.min, children: [_buildCreditText(), const SizedBox(height: 6), const ThemeMenu()]);
  }

  Widget _buildCreditText() {
    const Color phosphoGreen = Color(0xFF40C4FF); // vert foncé phosphorescent
    const Color glowGreen = Color(0xFF2979FF);    // halo lumineux

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            phosphoGreen.withOpacity(0.10),
            phosphoGreen.withOpacity(0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: phosphoGreen.withOpacity(0.45), width: 1),
        boxShadow: [
          BoxShadow(
            color: glowGreen.withOpacity(0.25),
            blurRadius: 8,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.code_rounded, color: phosphoGreen, size: 11),
          const SizedBox(width: 4),
          Text(
            '${tx('Créé par')} OSSINY BERNARD',
            style: TextStyle(
              color: phosphoGreen,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              fontStyle: FontStyle.italic,
              shadows: [
                Shadow(color: glowGreen, blurRadius: 6),
                Shadow(color: glowGreen, blurRadius: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context).currentLanguage;
    final isWhiteTurn = _game.turn == chess_lib.Color.WHITE;
    bool isBoardDisabled = false;
    if (widget.vsAI) {
      final isMyTurn = (widget.color == 'white' && isWhiteTurn) ||
          (widget.color == 'black' && !isWhiteTurn);
      isBoardDisabled = _isAITurn || !isMyTurn;
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFF1a1a2e),
      appBar: AppBar(
        leadingWidth: widget.isOnline ? 80 : null,
        leading: widget.isOnline
            ? Row(children: [
                IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white, size: 24),
                    onPressed: _quitterPartie),
                Icon(_isConnected ? Icons.wifi : Icons.wifi_off,
                color: _isConnected ? Colors.greenAccent : Colors.redAccent,
                size: 22),
              ])
            : Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(0.15),
                        Colors.white.withOpacity(0.05)
                      ]),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.3), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2))
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: Colors.white, size: 24),
                  onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (context) =>
                              LobbyScreen(username: widget.username))),
                ),
              ),
        // ✅ TITRE AVEC LOGO
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLogo(size: 28),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                widget.vsAI
                    ? '${AppTranslations.get('vs_ai', lang)} (${_getLevelName(_aiLevel)})'
                    : widget.isOnline
                        ? AppTranslations.get('online', lang)
                        : AppTranslations.get('chessboard', lang),
                style: const TextStyle(color: Colors.white, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.deepPurple,
        elevation: 0,
        actions: [
          const LanguageMenu(),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12)),
              child: Text(_status,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
          ),
          if (widget.isOnline) ...[
            Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green, width: 2)),
                  child: IconButton(
                      icon: const Icon(Icons.chat_bubble_outline, size: 20),
                      color: Colors.white,
                      onPressed: _toggleChat,
                      tooltip: AppTranslations.get('chat', lang)),
                ),
                if (_chatMessages.isNotEmpty && !_isChatVisible)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                      constraints:
                          const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text('${_chatMessages.length}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center),
                    ),
                  ),
              ],
            ),
          ],
          if (widget.isOnline && !widget.vsAI)
            Container(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green, width: 2)),
              child: _buildRefreshButton(),
            ),
          Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green, width: 2)),
            child: IconButton(
                icon: const Icon(Icons.history, size: 20),
                color: Colors.white,
                onPressed: _moveHistory.isNotEmpty ? _showMoveHistory : null,
                tooltip: AppTranslations.get('history', lang)),
          ),
          Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green, width: 2)),
            child: IconButton(
                icon: const Icon(Icons.account_circle, size: 22),
                color: Colors.white,
                onPressed: _navigateToProfile,
                tooltip: AppTranslations.get('my_profile', lang)),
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
            onError: (exception, stackTrace) {},
          ),
          color: const Color(0xFF1a1a2e),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLandscape = constraints.maxWidth > constraints.maxHeight;

              if (isLandscape) {
                // MODE PAYSAGE
                return Row(
                  children: [
                    // Colonne gauche
                    Container(
                      width: constraints.maxWidth * 0.15,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildPlayerInfo(
                            name: widget.opponentName ??
                                AppTranslations.get('waiting', lang),
                            colorLabel: widget.color == 'white'
                                ? AppTranslations.get('blacks', lang)
                                : AppTranslations.get('whites', lang),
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

                          // ✅ LOGO + CRÉDIT en mode paysage
                          Column(
                            children: [
                              _buildLogo(size: 36),
                              const SizedBox(height: 6),
                              _buildCredit(),
                            ],
                          ),

                          const Spacer(),

                          // Boutons d'action
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withOpacity(0.1),
                                    Colors.white.withOpacity(0.05)
                                  ]),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                  width: 1),
                            ),
                            child: Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: 36,
                                  child: ElevatedButton.icon(
                                    onPressed: _isAITurn ? null : _undoMove,
                                    icon: const Icon(Icons.undo, size: 14),
                                    label: Text(
                                        AppTranslations.get('undo', lang),
                                        style: TextStyle(fontSize: 11)),
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blueGrey,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: double.infinity,
                                  height: 36,
                                  child: ElevatedButton.icon(
                                    onPressed: _isAITurn ? null : _resetGame,
                                    icon: const Icon(Icons.refresh, size: 14),
                                    label: Text(
                                        AppTranslations.get('new_game', lang),
                                        style: TextStyle(fontSize: 11)),
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.deepOrange,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Spacer(),

                          _buildPlayerInfo(
                            name: widget.username,
                            colorLabel: widget.color == 'white'
                                ? AppTranslations.get('whites', lang)
                                : AppTranslations.get('blacks', lang),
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

                    // Échiquier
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
                                return GameBoard(
                                    game: _game,
                                    onMove: _onMove,
                                    disabled: isBoardDisabled,
                                    size: maxSize,
                                    flipped: widget.color == 'black');
                              },
                            ),
                          ),
                          if (_isChatVisible && widget.isOnline)
                            Positioned(
                              right: 0,
                              top: 0,
                              bottom: 0,
                              width: 280,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: BackdropFilter(
                                  filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                                  child: ChatWidget(
                                      currentPlayerId: widget.playerId,
                                      messages: _chatMessages,
                                      onSendMessage: _sendChatMessage,
                                      typingUsername: _typingUsername),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              } else {
                // MODE PORTRAIT
                return Column(
                  children: [
                    _buildPlayerInfo(
                      name: widget.opponentName ??
                          AppTranslations.get('waiting', lang),
                      colorLabel: widget.color == 'white'
                          ? AppTranslations.get('blacks', lang)
                          : AppTranslations.get('whites', lang),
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

                    // Échiquier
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
                                  return GameBoard(
                                      game: _game,
                                      onMove: _onMove,
                                      disabled: isBoardDisabled,
                                      size: size,
                                      flipped: widget.color == 'black');
                                },
                              ),
                            ),
                          ),
                          if (_isChatVisible && widget.isOnline)
                            Positioned(
                              right: 0,
                              top: 0,
                              bottom: MediaQuery.of(context).viewInsets.bottom,
                              width: MediaQuery.of(context).size.width * 0.8,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: BackdropFilter(
                                  filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                                  child: ChatWidget(
                                      currentPlayerId: widget.playerId,
                                      messages: _chatMessages,
                                      onSendMessage: _sendChatMessage,
                                      typingUsername: _typingUsername),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    _buildPlayerInfo(
                      name: widget.username,
                      colorLabel: widget.color == 'white'
                          ? AppTranslations.get('whites', lang)
                          : AppTranslations.get('blacks', lang),
                      timeSeconds: widget.color == 'white'
                          ? _whiteTimeSeconds
                          : _blackTimeSeconds,
                      isActive: (widget.color == 'white') == isWhiteTurn,
                      avatarColor: _currentUserAvatarColor,
                      avatarInitials: _currentUserAvatarInitials,
                      avatarUrl: _currentUserAvatarUrl,
                      isOpponent: false,
                    ),

                    // ✅ BARRE DU BAS AVEC BOUTONS + LOGO + CRÉDIT
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withOpacity(0.1),
                            Colors.white.withOpacity(0.05)
                          ],
                        ),
                        border: Border(
                            top: BorderSide(
                                color: Colors.white.withOpacity(0.2),
                                width: 1)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _isAITurn ? null : _undoMove,
                                  icon: const Icon(Icons.undo, size: 18),
                                  label: Text(AppTranslations.get('undo', lang),
                                      style: TextStyle(fontSize: 12)),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blueGrey,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 8),
                                      minimumSize: const Size(0, 36)),
                                ),
                                // ✅ LOGO AU CENTRE des boutons
                                _buildLogo(size: 34),
                                ElevatedButton.icon(
                                  onPressed: _isAITurn ? null : _resetGame,
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: Text(
                                      AppTranslations.get('new_game', lang),
                                      style: TextStyle(fontSize: 12)),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.deepOrange,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 8),
                                      minimumSize: const Size(0, 36)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            // ✅ CRÉDIT EN BAS
                            _buildCredit(),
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
