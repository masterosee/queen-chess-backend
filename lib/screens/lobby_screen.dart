import 'dart:io';
import 'dart:ui';
import 'dart:html' as html;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/learn3d_button.dart';
import '../widgets/variant_button.dart';
import '../widgets/hex_icon_button.dart';
import 'package:flutter/services.dart';
import '../services/game_service.dart';
import '../services/premium_service.dart';
import '../widgets/premium_request_dialog.dart';
import '../config/language_provider.dart';
import '../config/translations.dart';
import 'game_screen.dart';
import 'login_screen.dart';
import 'payment_screen.dart';

// Import conditionnel pour le web
import 'dart:html' as html show window;

class LobbyScreen extends StatefulWidget {
  final String username;
  const LobbyScreen({super.key, required this.username});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen>
    with TickerProviderStateMixin {
  String _username = 'Joueur${DateTime.now().millisecondsSinceEpoch % 1000}';
  bool _isLoading = false;
  bool _isTestingConnection = false;
  bool _isServerOnline = false;
  int? _selectedTimeMinutes;

  // Statut Premium
  SubscriptionStatus? _subscriptionStatus;
  bool _isLoadingStatus = false;

  // États de hover pour les cartes
  bool _hoverIA = false;
  bool _hoverCreate = false;
  bool _hoverJoin = false;
  bool _hoverManual = false;
  bool _hoverVariant = false;
  bool _hoverPremium = false;

  // Controllers d'animation
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _username = widget.username;
    _checkServerStatus();
    _loadSubscriptionStatus();

    // Configuration des animations
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  // Retour au login avec confirmation
  void _returnToLogin() {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.logout, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            Text(
              AppTranslations.get('return_to_login', lang),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Text(
          AppTranslations.get('confirm_return', lang),
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppTranslations.get('cancel', lang),
              style: const TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const LoginScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.black,
            ),
            child: Text(AppTranslations.get('confirm', lang)),
          ),
        ],
      ),
    );
  }

  /// Charger le statut d'abonnement
  Future<void> _loadSubscriptionStatus() async {
    setState(() => _isLoadingStatus = true);

    try {
      final status = await PremiumService.checkSubscriptionStatus(_username);
      if (mounted) {
        setState(() {
          _subscriptionStatus = status;
        });
        print('✅ Statut chargé: ${status.type}');
      }
    } catch (e) {
      print('❌ Erreur chargement statut: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingStatus = false);
      }
    }
  }

  /// Vérifier l'état du serveur
  Future<void> _checkServerStatus() async {
    setState(() => _isTestingConnection = true);
    try {
      _isServerOnline = await GameService.testConnection();
    } catch (e) {
      _isServerOnline = false;
    } finally {
      if (mounted) {
        setState(() => _isTestingConnection = false);
      }
    }
  }

  /// Dialog de sélection du temps de jeu
    Future<int?> _showTimerSelectionDialog({bool allowUnlimited = true}) async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    return await showDialog<int?>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.timer, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            Text(
              AppTranslations.get('choose_time', lang),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppTranslations.get('select_duration', lang),
                style: const TextStyle(fontSize: 14, color: Colors.white70),
              ),
              const SizedBox(height: 20),
              _buildTimeOption(context, 3, '3 minutes',
                  AppTranslations.get('blitz_fast', lang)),
              _buildTimeOption(context, 5, '5 minutes',
                  AppTranslations.get('blitz_standard', lang)),
              _buildTimeOption(context, 10, '10 minutes',
                  AppTranslations.get('rapid', lang)),
              _buildTimeOption(context, 15, '15 minutes',
                  AppTranslations.get('classic', lang)),
              _buildTimeOption(context, 30, '30 minutes',
                  AppTranslations.get('long_game', lang)),
              _buildTimeOption(context, 45, '45 minutes',
                  AppTranslations.get('long_game', lang)),
              _buildTimeOption(context, 60, '60 minutes',
                  AppTranslations.get('long_game', lang)),
              _buildTimeOption(context, 90, '90 minutes',
                  AppTranslations.get('long_game', lang)),
                         if (allowUnlimited) ...[
                const Divider(height: 30, color: Colors.white24),
                _buildTimeOption(
                  context,
                  null,
                  AppTranslations.get('unlimited', lang),
                  AppTranslations.get('free_game', lang),
                  isUnlimited: true,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppTranslations.get('cancel', lang),
              style: const TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
        ],
      ),
    );
  }

  /// Widget pour les options de temps
  Widget _buildTimeOption(
    BuildContext context,
    int? minutes,
    String title,
    String subtitle, {
    bool isUnlimited = false,
  }) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: Colors.black.withOpacity(0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: const Color(0xFFFFD700).withOpacity(0.3)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isUnlimited
                ? const Color(0xFF00CED1).withOpacity(0.2)
                : const Color(0xFFFFD700).withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isUnlimited ? Icons.all_inclusive : Icons.timer,
            color:
                isUnlimited ? const Color(0xFF00CED1) : const Color(0xFFFFD700),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.white70),
        ),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFFFFD700)),
        onTap: () => Navigator.pop(context, minutes),
      ),
    );
  }

  /// Créer une partie en ligne
  void _createOnlineGame() async {
    if (!_isServerOnline) {
      await _showServerErrorDialog();
      return;
    }

    if (_username.isEmpty) {
      final lang =
          Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
      _showErrorDialog(AppTranslations.get('enter_username_warning', lang));
      return;
    }

    final canAccess = _subscriptionStatus?.canAccessMultiplayer ?? false;

    if (!canAccess) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentScreen(username: _username),
        ),
      );
      await _loadSubscriptionStatus();
      return;
    }

      final timeMinutes = await _showTimerSelectionDialog(allowUnlimited: false);
    if (timeMinutes == null || !mounted) return;

    setState(() => _isLoading = true);
    try {
      final gameData = await GameService.createGame(_username, timePerPlayer: timeMinutes);
      if (!mounted) return;

      final gameId = gameData['game_id'];
      await _showGameIdDialog(gameId);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => GameScreen(
            gameId: gameId,
            playerId: gameData['player_id'],
            username: _username,
            color: 'white',
            isOnline: true,
            opponentName: 'En attente...',
            timePerPlayerMinutes: timeMinutes,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showErrorDialog('Erreur: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Dialog pour rejoindre une partie
  void _joinGameDialog() async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    if (_subscriptionStatus != null &&
        !_subscriptionStatus!.canAccessMultiplayer) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentScreen(username: _username),
        ),
      );
      await _loadSubscriptionStatus();
      return;
    }

    if (!_isServerOnline) {
      _showServerErrorDialog();
      return;
    }

    if (_username.isEmpty) {
      _showErrorDialog(AppTranslations.get('enter_username_warning', lang));
      return;
    }

    final gameIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.login, color: Color(0xFF00CED1)),
            const SizedBox(width: 10),
            Text(
              AppTranslations.get('join_game', lang),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${AppTranslations.get('game_id', lang)} ',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: gameIdController,
              decoration: InputDecoration(
                hintText: 'Ex: 42',
                hintStyle: const TextStyle(color: Colors.white54),
                prefixIcon: const Icon(Icons.numbers, color: Color(0xFFFFD700)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFFFD700)),
                ),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF00CED1)),
                ),
              ),
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            Text(
              'Nom du joueur: $_username',
              style: const TextStyle(color: Color(0xFF00CED1), fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppTranslations.get('cancel', lang),
              style: const TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _joinGame(gameIdController.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.black,
            ),
            child: Text(AppTranslations.get('join_game', lang)),
          ),
        ],
      ),
    );
  }

  /// Rejoindre une partie existante
  void _joinGame(String gameId) async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    if (gameId.isEmpty) {
      _showErrorDialog('Veuillez entrer un ID de partie');
      return;
    }

    if (!_isServerOnline) {
      _showServerErrorDialog();
      return;
    }

    // Le temps est impose par le createur (enregistre sur le serveur)
    if (!mounted) return;

    final parsedId = int.tryParse(gameId);
    if (parsedId == null) {
      _showErrorDialog('ID de partie invalide');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final gameData = await GameService.joinGame(parsedId, _username);
      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => GameScreen(
            gameId: gameData['game_id'],
            playerId: gameData['player_id'],
            username: _username,
            color: 'black',
            isOnline: true,
            opponentName: gameData['host_name'] ?? 'Hôte',
            timePerPlayerMinutes: (gameData['time_per_player'] as num?)?.toInt(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showErrorDialog('Impossible de rejoindre la partie :\n$e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 🆕 Créer une partie contre IA
  void _createAIGame() async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    if (_username.isEmpty) {
      _showErrorDialog(AppTranslations.get('enter_username_warning', lang));
      return;
    }

    final selectedLevel = await _showAILevelSelectionDialog();
    if (selectedLevel == null || !mounted) return;

    final selectedColor = await _showColorSelectionDialog();
    if (selectedColor == null || !mounted) return;

    final timeMinutes = await _showTimerSelectionDialog();
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return EngineSelectionDialog(
          skillLevel: selectedLevel,
          onEngineSelected: (String engineType) {
            Navigator.pop(dialogContext);

            final levelName = _getAILevelName(selectedLevel);
            final gameId = DateTime.now().millisecondsSinceEpoch;

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => GameScreen(
                  gameId: gameId,
                  playerId: 1,
                  username: _username,
                  color: selectedColor,
                  isOnline: false,
                  vsAI: true,
                  aiLevel: selectedLevel,
                  opponentName: engineType == 'stockfish'
                      ? '🐟 Stockfish $levelName'
                      : '🧠 Alpha-Beta $levelName',
                  timePerPlayerMinutes: timeMinutes,
                  engineType: engineType,
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _getAILevelName(int level) {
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
        return 'Niveau $level';
    }
  }

  /// Dialog de sélection du niveau IA
  Future<int?> _showAILevelSelectionDialog() async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;
    final isFree = _subscriptionStatus?.isFree ?? true;

    return await showDialog<int?>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.psychology, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            Text(
              AppTranslations.get('choose_ai_level', lang),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isFree)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00CED1).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF00CED1).withOpacity(0.3),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: Color(0xFF00CED1), size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Version gratuite : Niveaux 1-2 seulement',
                          style: TextStyle(
                            color: Color(0xFF00CED1),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              _buildAILevelOption(context, 1,
                  AppTranslations.get('beginner', lang), 'ELO ~800', true),
              _buildAILevelOption(context, 2, AppTranslations.get('easy', lang),
                  'ELO ~1200', true),
              _buildAILevelOption(context, 3,
                  AppTranslations.get('medium', lang), 'ELO ~1400', !isFree),
              _buildAILevelOption(context, 4, AppTranslations.get('hard', lang),
                  'ELO ~1600', !isFree),
              _buildAILevelOption(context, 5,
                  AppTranslations.get('expert', lang), 'ELO ~1700+', !isFree),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppTranslations.get('cancel', lang),
              style: const TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
        ],
      ),
    );
  }

  /// Widget pour les options de niveau IA
  Widget _buildAILevelOption(
    BuildContext context,
    int level,
    String name,
    String description,
    bool canAccess,
  ) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: canAccess ? Colors.black.withOpacity(0.5) : Colors.grey[800],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: canAccess
              ? const Color(0xFFFFD700).withOpacity(0.3)
              : Colors.grey.withOpacity(0.3),
        ),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: canAccess
                ? const Color(0xFFFFD700).withOpacity(0.2)
                : Colors.grey.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            canAccess ? Icons.smart_toy : Icons.lock,
            color: canAccess ? const Color(0xFFFFD700) : Colors.grey,
          ),
        ),
        title: Row(
          children: [
            Text(
              name,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: canAccess ? Colors.white : Colors.grey,
              ),
            ),
            const SizedBox(width: 8),
            if (!canAccess)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  '💎 Premium',
                  style: TextStyle(
                    color: Color(0xFFFFD700),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Text(
          description,
          style: TextStyle(color: canAccess ? Colors.white70 : Colors.grey),
        ),
        trailing: Icon(
          canAccess ? Icons.chevron_right : Icons.lock,
          color: canAccess ? const Color(0xFFFFD700) : Colors.grey,
        ),
        onTap: canAccess
            ? () => Navigator.pop(context, level)
            : () async {
                Navigator.pop(context);
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PaymentScreen(username: _username),
                  ),
                );
                await _loadSubscriptionStatus();
              },
      ),
    );
  }

  /// Dialog de sélection de couleur
  Future<String?> _showColorSelectionDialog() async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    return await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.palette, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            Text(
              AppTranslations.get('choose_color', lang),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Avec quelle couleur voulez-vous jouer ?',
              style: TextStyle(fontSize: 14, color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              color: Colors.black.withOpacity(0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.white.withOpacity(0.3)),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.circle,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                title: Text(
                  AppTranslations.get('whites', lang),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  AppTranslations.get('you_start', lang),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                trailing:
                    const Icon(Icons.chevron_right, color: Color(0xFFFFD700)),
                onTap: () => Navigator.pop(context, 'white'),
              ),
            ),
            Card(
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              color: Colors.black.withOpacity(0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.withOpacity(0.5)),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.circle,
                    color: Colors.black,
                    size: 24,
                  ),
                ),
                title: Text(
                  AppTranslations.get('blacks', lang),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  AppTranslations.get('ai_starts', lang),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                trailing:
                    const Icon(Icons.chevron_right, color: Color(0xFFFFD700)),
                onTap: () => Navigator.pop(context, 'black'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppTranslations.get('cancel', lang),
              style: const TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
        ],
      ),
    );
  }

  /// Ouvrir le manuel PDF
  Future<void> _openVariant() async {
    // Lien desactive temporairement (site encore en construction).
    // Pour le reactiver, remplacer _showComingSoon(); par :
    // await launchUrl(Uri.parse('https://chessqueenmeta-ossinyb.web.app/'),
    //     mode: LaunchMode.externalApplication);
    _showComingSoon();
  }

  /// Petit message elegant "Bientot disponible" (transparent, halo vert)
  void _showComingSoon() {
    if (!mounted) return;
    final screenW = MediaQuery.of(context).size.width;
    final w = screenW < 392 ? screenW - 32 : 360.0;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: w,
      padding: EdgeInsets.zero,
      duration: const Duration(milliseconds: 2400),
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1622).withOpacity(0.85),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: const Color(0xFF00E676).withOpacity(0.6), width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00E676).withOpacity(0.25),
              blurRadius: 14,
            ),
          ],
        ),
        child: const Text(
          'Bient\u00f4t disponible  \u00b7  Available soon  \u00b7  Pr\u00f3ximamente',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ),
    ));
  }
  static const String _learn3dUrl = 'https://chess-classroom-ml3m.onrender.com/accounts/login/';

  Future<void> _openLearn3D() async {
    if (_learn3dUrl.contains('REMPLACE')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Bient\u00f4t disponible  |  Coming soon  |  Pr\u00f3ximamente')));
      }
      return;
    }
    await launchUrl(Uri.parse(_learn3dUrl),
        mode: LaunchMode.externalApplication);
  }

  Future<void> _openManual() async {
    const pdfUrl =
        'https://drive.google.com/file/d/1SwB6mWoFRD0FoH_y6kozCW5SSxovQx2o/view?usp=sharing';

    if (kIsWeb) {
      html.window.open(pdfUrl, '_blank');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📖 Guide des échecs ouvert !'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      final uri = Uri.parse(pdfUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          _showErrorDialog('Impossible d\'ouvrir le guide.');
        }
      }
    }
  }

  /// Dialog d'affichage de l'ID de partie créée
  Future<void> _showGameIdDialog(int gameId) async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.celebration, color: Color(0xFF00CED1)),
            const SizedBox(width: 10),
            Text(
              AppTranslations.get('game_created', lang),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppTranslations.get('game_created_success', lang),
              style: const TextStyle(fontSize: 16, color: Colors.white70),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFD700), width: 2),
              ),
              child: Column(
                children: [
                  Text(
                    AppTranslations.get('game_id', lang),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00CED1),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$gameId',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.copy, color: Color(0xFFFFD700)),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: '$gameId'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text(AppTranslations.get('id_copied', lang)),
                              backgroundColor: Colors.green,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        tooltip: 'Copier l\'ID',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF00CED1).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      color: Color(0xFF00CED1), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppTranslations.get('share_id', lang),
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF00CED1)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.check),
            label: Text(AppTranslations.get('understood', lang)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dialog d'erreur serveur
  Future<void> _showServerErrorDialog() async {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            Text(
              AppTranslations.get('server_offline', lang),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Le serveur Django n\'est pas démarré.',
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 10),
            Text(
              'Pour démarrer le serveur :',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 5),
            Text('1. Ouvrez un terminal',
                style: TextStyle(color: Color(0xFF00CED1))),
            Text('2. cd chess_backend',
                style: TextStyle(color: Color(0xFF00CED1))),
            Text('3. python manage.py runserver',
                style: TextStyle(color: Color(0xFF00CED1))),
            SizedBox(height: 10),
            Text(
              'Le mode hors ligne et contre IA restent disponibles.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              AppTranslations.get('ok', lang),
              style: const TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
              _checkServerStatus();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.black,
            ),
            child: const Text('Retester'),
          ),
        ],
      ),
    );
  }

  /// Dialog d'erreur générique
  void _showErrorDialog(String message) {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.error, color: Colors.red),
            const SizedBox(width: 10),
            Text(
              AppTranslations.get('error', lang),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppTranslations.get('ok', lang),
              style: const TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
        ],
      ),
    );
  }

  /// Widget de statut Premium dans l'AppBar
  Widget _buildPremiumStatusWidget() {
    final lang =
        Provider.of<LanguageProvider>(context, listen: false).currentLanguage;

    if (_isLoadingStatus) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFFD700)),
        ),
      );
    }

    if (_subscriptionStatus == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _subscriptionStatus!.isPremium
            ? const Color(0xFFFFD700).withOpacity(0.2)
            : const Color(0xFF00CED1).withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _subscriptionStatus!.isPremium
              ? const Color(0xFFFFD700)
              : const Color(0xFF00CED1),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _subscriptionStatus!.isPremium ? Icons.star : Icons.star_border,
            color: _subscriptionStatus!.isPremium
                ? const Color(0xFFFFD700)
                : const Color(0xFF00CED1),
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            _subscriptionStatus!.type.toUpperCase(),
            style: TextStyle(
              color: _subscriptionStatus!.isPremium
                  ? const Color(0xFFFFD700)
                  : const Color(0xFF00CED1),
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Ellipse complète 360° avec décalage de rotation.
  //
  // - radiusX > radiusY : ellipse horizontale → les noms ont plus de place
  //   sur les côtés et ne se chevauchent pas en bas.
  // - startAngle = π/total : décale d'un demi-pas pour qu'aucun nom ne
  //   tombe exactement tout en bas (évite deux noms côte à côte au centre).
  //
  // Pour ajouter un prénom : l'ajouter dans la liste `names` du build,
  // l'ellipse se recalcule automatiquement.
  // ─────────────────────────────────────────────────────────────────────────

  /// Positionne un nom sur une ellipse complète (360°) avec offset.
  Widget _buildNameOnCircle(
    String name,
    int index,
    int total,
    bool isLandscape,
  ) {
    // Ellipse : plus large que haute pour éviter l'entassement horizontal
    final radiusX = isLandscape ? 78.0 : 90.0;
    final radiusY = isLandscape ? 42.0 : 52.0;

    // Décalage d'un demi-pas : aucun nom au sommet exact ni tout en bas
    final startAngle = math.pi / total;
    final angle = startAngle + 2 * math.pi * index / total;

    final x = radiusX * math.sin(angle);
    final y = -radiusY * math.cos(angle);

    return Transform.translate(
      offset: Offset(x, y),
      child: Text(
        name,
        style: const TextStyle(
          color: Color(0xFF39FF14),
          fontSize: 9,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          shadows: [
            Shadow(
              color: Color(0xFF39FF14),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }

  /// Bouton hexagonal personnalisé avec glassmorphisme
  Widget _buildHexagonButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required bool isHovered,
    required Function(bool) onHover,
    bool isPremiumFeature = false,
  }) {
    final isAccessible =
        !isPremiumFeature || (_subscriptionStatus?.isPremium ?? false);

    return MouseRegion(
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: GestureDetector(
        onTap: isAccessible ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          transform: Matrix4.identity()
            ..scale(isHovered ? 1.05 : 1.0)
            ..rotateZ(isHovered ? 0.01 : 0),
          child: Stack(
            children: [
              ClipPath(
                clipper: HexagonClipper(),
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isAccessible
                          ? [
                              Colors.white.withOpacity(0.05),
                              Colors.white.withOpacity(0.02),
                            ]
                          : [
                              Colors.grey.withOpacity(0.05),
                              Colors.grey.withOpacity(0.02),
                            ],
                    ),
                    border: Border.all(
                      color: isHovered
                          ? color.withOpacity(0.6)
                          : color.withOpacity(0.3),
                      width: isHovered ? 2.5 : 1.5,
                    ),
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      color: Colors.black.withOpacity(0.2),
                    ),
                  ),
                ),
              ),
              ClipPath(
                clipper: HexagonClipper(),
                child: Container(
                  height: 140,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              color.withOpacity(0.4),
                              color.withOpacity(0.1),
                            ],
                          ),
                          boxShadow: isHovered
                              ? [
                                  BoxShadow(
                                    color: color.withOpacity(0.5),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : [],
                        ),
                        child: Icon(
                          isAccessible ? icon : Icons.lock,
                          color: isAccessible ? color : Colors.grey,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color:
                                    isAccessible ? Colors.white : Colors.grey,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isPremiumFeature && !isAccessible)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFFFFD700).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  '💎',
                                  style: TextStyle(fontSize: 8),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 10,
                          color: isAccessible
                              ? Colors.white.withOpacity(0.7)
                              : Colors.grey.withOpacity(0.5),
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context).currentLanguage;

    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF1a1a2e),
        child: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/backgroundyl.png'),
              fit: BoxFit.cover,
              onError: null,
            ),
          ),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.5),
                      Colors.black.withOpacity(0.7),
                      Colors.black.withOpacity(0.6),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  title: Row(
                    children: [
                      InkWell(
                        onTap: _returnToLogin,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFFFD700).withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/images/logo.png',
                                height: 40,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(Icons.emoji_events,
                                      color: Color(0xFFFFD700), size: 40);
                                },
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.home,
                                color: Color(0xFFFFD700),
                                size: 20,
                              ),
                              const SizedBox(width: 4),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    _buildPremiumStatusWidget(),
                    const SizedBox(width: 16),
                  ],
                ),
              ),
              Positioned.fill(
                top: kToolbarHeight + MediaQuery.of(context).padding.top,
                child: SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isLandscape =
                          constraints.maxWidth > constraints.maxHeight;

                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isLandscape ? 16 : 20,
                              vertical: isLandscape ? 8 : 12,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  children: [
                                    Container(
                                      padding:
                                          EdgeInsets.all(isLandscape ? 12 : 16),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.white.withOpacity(0.1),
                                            Colors.white.withOpacity(0.05),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: const Color(0xFFFFD700)
                                              .withOpacity(0.3),
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(20),
                                        child: BackdropFilter(
                                          filter: ImageFilter.blur(
                                              sigmaX: 10, sigmaY: 10),
                                          child: Row(
                                            children: [
                                              ScaleTransition(
                                                scale: _pulseAnimation,
                                                child: CircleAvatar(
                                                  radius: isLandscape ? 18 : 20,
                                                  backgroundColor:
                                                      const Color(0xFFFFD700)
                                                          .withOpacity(0.3),
                                                  child: Text(
                                                    _username.isNotEmpty
                                                        ? _username[0]
                                                            .toUpperCase()
                                                        : 'J',
                                                    style: TextStyle(
                                                      color: const Color(
                                                          0xFFFFD700),
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize:
                                                          isLandscape ? 14 : 18,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      '${AppTranslations.get('welcome_user', lang)}$_username',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: isLandscape
                                                            ? 14
                                                            : 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    if (_subscriptionStatus !=
                                                        null)
                                                      Text(
                                                        _subscriptionStatus!
                                                                .isPremium
                                                            ? AppTranslations.get(
                                                                'premium_access',
                                                                lang)
                                                            : AppTranslations.get(
                                                                'free_version',
                                                                lang),
                                                        style: TextStyle(
                                                          color: _subscriptionStatus!
                                                                  .isPremium
                                                              ? const Color(
                                                                  0xFFFFD700)
                                                              : const Color(
                                                                  0xFF00CED1),
                                                          fontSize: isLandscape
                                                              ? 10
                                                              : 12,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: isLandscape ? 10 : 16),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isLandscape ? 10 : 12,
                                        vertical: isLandscape ? 6 : 8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            const Color(0xFF00CED1)
                                                .withOpacity(0.2),
                                            const Color(0xFF9c88ff)
                                                .withOpacity(0.2),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: const Color(0xFF00CED1)
                                              .withOpacity(0.3),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.code,
                                            color: const Color(0xFF00FF88),
                                            size: isLandscape ? 14 : 16,
                                          ),
                                          SizedBox(width: isLandscape ? 6 : 8),
                                          Text(
                                            AppTranslations.get(
                                                'created_by_ossiny', lang),
                                            style: TextStyle(
                                              color: const Color(0xFF00FF88),
                                              fontSize: isLandscape ? 10 : 12,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.5,
                                             shadows: [Shadow(color: Color(0xFF00FF88), blurRadius: 8)],),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: isLandscape ? 12 : 20),
                                    Wrap(
                                      spacing: isLandscape ? 12 : 20,
                                      runSpacing: isLandscape ? 12 : 20,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: isLandscape ? 140 : 160,
                                          child: HexIconButton(title: AppTranslations.get('play_vs_ai', lang), subtitle: AppTranslations.get('train_yourself', lang), icon: Icons.psychology, color: const Color(0xFF00CED1), onTap: _createAIGame),
                                        ),
                                        SizedBox(
                                          width: isLandscape ? 140 : 160,
                                          child: HexIconButton(title: AppTranslations.get('create_game', lang), subtitle: AppTranslations.get('online', lang), icon: Icons.add_circle, color: const Color(0xFFFFD700), locked: _subscriptionStatus?.isFree ?? true, onTap: _createOnlineGame),
                                        ),
                                        SizedBox(
                                          width: isLandscape ? 140 : 160,
                                          child: HexIconButton(title: AppTranslations.get('join_game', lang), subtitle: AppTranslations.get('with_id', lang), icon: Icons.login, color: const Color(0xFF9c88ff), locked: _subscriptionStatus?.isFree ?? true, onTap: _joinGameDialog),
                                        ),
                                        SizedBox(
                                          width: isLandscape ? 140 : 160,
                                          child: HexIconButton(title: AppTranslations.get('learn_chess_3d', lang), subtitle: AppTranslations.get('learn_3d_sub', lang), color: const Color(0xFF00E676), shadowColor: const Color(0xFF008744), onTap: _openLearn3D),
                                        ),
                                        SizedBox(width: isLandscape ? 140 : 160, child: HexIconButton(title: VariantTexts.title(lang), subtitle: VariantTexts.sub(lang), color: const Color(0xFFFFD54F), shadowColor: const Color(0xFF9A6B00), onTap: _openVariant)),
                                        if (_subscriptionStatus?.isFree ?? true)
                                          SizedBox(
                                            width: isLandscape ? 140 : 160,
                                            child: _buildHexagonButton(
                                              title: AppTranslations.get(
                                                  'premium', lang),
                                              subtitle: AppTranslations.get(
                                                  'unlock_all', lang),
                                              icon: Icons.lock_open,
                                              color: Colors.orange,
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        PaymentScreen(
                                                            username:
                                                                _username),
                                                  ),
                                                ).then((_) {
                                                  _loadSubscriptionStatus();
                                                });
                                              },
                                              isHovered: _hoverPremium,
                                              onHover: (hover) => setState(
                                                  () => _hoverPremium = hover),
                                              isPremiumFeature: false,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (_isLoading)
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      children: [
                                        ScaleTransition(
                                          scale: _pulseAnimation,
                                          child:
                                              const CircularProgressIndicator(
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Color(0xFFFFD700)),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        const Text(
                                          'Connexion en cours...',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: isLandscape ? 12 : 20,
                                      bottom: isLandscape ? 8 : 16,
                                    ),
                                    child: Container(
                                      padding:
                                          EdgeInsets.all(isLandscape ? 12 : 16),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.white.withOpacity(0.05),
                                            Colors.white.withOpacity(0.02),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: const Color(0xFF39FF14)
                                              .withOpacity(0.2),
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            AppTranslations.get(
                                                'dedicated_to',
                                                Provider.of<LanguageProvider>(
                                                        context)
                                                    .currentLanguage),
                                            style: TextStyle(
                                              color: const Color(0xFFFFD700),
                                              fontSize: isLandscape ? 12 : 14,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 1.2,
                                            ),
                                          ),
                                          SizedBox(
                                              height: isLandscape ? 16 : 20),
                                          SizedBox(
                                            height: isLandscape ? 104 : 124,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                // ── Cercle complet 360° ──────────────────────
                                                // Pour ajouter un prénom : ajoutez-le à la
                                                // liste, le cercle se recalcule tout seul.
                                                // ─────────────────────────────────────────────
                                                ...() {
                                                  const names = [
                                                    'Oliver',
                                                    'Lori-Ann',
                                                    'Kevin',
                                                    'Amaëlla',
                                                    'Marvens',
                                                    'Lily',
                                                    'Sylvie',
                                                    'Yami',
                                                    'Claude',
                                                  ];
                                                  return List.generate(
                                                    names.length,
                                                    (i) => _buildNameOnCircle(
                                                      names[i],
                                                      i,
                                                      names.length,
                                                      isLandscape,
                                                    ),
                                                  );
                                                }(),
                                              ],
                                            ),
                                          ),
                                          SizedBox(
                                              height: isLandscape ? 16 : 20),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withOpacity(0.05),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Image.asset(
                                                  'assets/images/logo.png',
                                                  height: isLandscape ? 24 : 28,
                                                  errorBuilder: (context, error,
                                                      stackTrace) {
                                                    return Icon(
                                                      Icons.emoji_events,
                                                      color: const Color(
                                                          0xFFFFD700),
                                                      size:
                                                          isLandscape ? 24 : 28,
                                                    );
                                                  },
                                                ),
                                              ),
                                              SizedBox(
                                                  width: isLandscape ? 8 : 12),
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Text(
                                                    'QueenChessMeta',
                                                    style: TextStyle(
                                                      color: Color(0xFFFFD700),
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  Text(
                                                    '© ${DateTime.now().year}',
                                                    style: TextStyle(
                                                      color: Colors.white
                                                          .withOpacity(0.5),
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HexagonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;

    path.moveTo(w * 0.25, 0);
    path.lineTo(w * 0.75, 0);
    path.lineTo(w, h * 0.5);
    path.lineTo(w * 0.75, h);
    path.lineTo(w * 0.25, h);
    path.lineTo(0, h * 0.5);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class EngineSelectionDialog extends StatefulWidget {
  final int skillLevel;
  final Function(String engineType) onEngineSelected;

  const EngineSelectionDialog({
    Key? key,
    required this.skillLevel,
    required this.onEngineSelected,
  }) : super(key: key);

  @override
  State<EngineSelectionDialog> createState() => _EngineSelectionDialogState();
}

class _EngineSelectionDialogState extends State<EngineSelectionDialog> {
  String _selectedEngine = 'stockfish';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a1a2e),
              Color(0xFF16213e),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: const Color(0xFFFFD700).withOpacity(0.3), width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.psychology,
                      color: Color(0xFFFFD700), size: 28),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Choisir le moteur IA',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildEngineOption(
                engineType: 'stockfish',
                title: '🐟 Stockfish',
                subtitle: 'Moteur professionnel (2200+ ELO)',
                description:
                    'Le moteur d\'échecs le plus puissant au monde. Utilisé par les champions.',
                icon: Icons.star,
                gradient: const [Color(0xFF0055A4), Color(0xFF00CED1)],
              ),
              const SizedBox(height: 16),
              _buildEngineOption(
                engineType: 'alpha-beta',
                title: '🧠 Alpha-Beta',
                subtitle: 'Algorithme Python personnalisé',
                description:
                    'Notre propre moteur développé avec l\'algorithme Alpha-Beta. Plus rapide.',
                icon: Icons.code,
                gradient: const [Color(0xFFFF6347), Color(0xFFFFD700)],
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD700), Color(0xFF00CED1)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withOpacity(0.4),
                      blurRadius: 15,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      widget.onEngineSelected(_selectedEngine);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: const Center(
                      child: Text(
                        'DÉMARRER LA PARTIE',
                        style: TextStyle(
                          color: Color(0xFF1a1a2e),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEngineOption({
    required String engineType,
    required String title,
    required String subtitle,
    required String description,
    required IconData icon,
    required List<Color> gradient,
  }) {
    final isSelected = _selectedEngine == engineType;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedEngine = engineType;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(colors: gradient)
              : LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.1),
                    Colors.white.withOpacity(0.05),
                  ],
                ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? gradient[0].withOpacity(0.8)
                : Colors.white.withOpacity(0.2),
            width: isSelected ? 3 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: gradient[0].withOpacity(0.4),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.2)
                    : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : Colors.white70,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected ? Colors.white : Colors.white54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected ? Colors.white70 : Colors.white38,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check,
                  color: gradient[0],
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
