import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:math' as math;

import '../services/game_service.dart';
import '../services/premium_service.dart';
import '../widgets/premium_request_dialog.dart';
import 'game_screen.dart';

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
  Future<int?> _showTimerSelectionDialog() async {
    return await showDialog<int?>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.timer, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            const Text(
              'Choisir le temps de jeu',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Sélectionnez la durée pour chaque joueur:',
                style: TextStyle(fontSize: 14, color: Colors.white70),
              ),
              const SizedBox(height: 20),
              _buildTimeOption(context, 3, '3 minutes', 'Blitz rapide ⚡'),
              _buildTimeOption(context, 5, '5 minutes', 'Blitz standard'),
              _buildTimeOption(context, 10, '10 minutes', 'Rapide 🎯'),
              _buildTimeOption(context, 15, '15 minutes', 'Classique'),
              _buildTimeOption(context, 30, '30 minutes', 'Longue partie ♟️'),
              const Divider(height: 30, color: Colors.white24),
              _buildTimeOption(
                context,
                null,
                'Sans limite',
                'Partie libre ∞',
                isUnlimited: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler',
                style: TextStyle(color: Color(0xFF00CED1))),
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
      _showErrorDialog('Veuillez entrer un nom de joueur');
      return;
    }

    final canAccess = _subscriptionStatus?.canAccessMultiplayer ?? false;

    if (!canAccess) {
      final requested = await showPremiumRequestDialog(
        context,
        username: _username,
        featureName: 'Multijoueur en ligne',
        accessType: 'PREMIUM',
      );

      if (requested) {
        await _loadSubscriptionStatus();
      }
      return;
    }

    final timeMinutes = await _showTimerSelectionDialog();
    if (timeMinutes == null && !mounted) return;

    setState(() => _isLoading = true);
    try {
      final gameData = await GameService.createGame(_username);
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
      setState(() => _isLoading = false);
    }
  }

  /// Dialog pour rejoindre une partie
  void _joinGameDialog() {
    if (_subscriptionStatus != null &&
        !_subscriptionStatus!.canAccessMultiplayer) {
      showPremiumRequestDialog(
        context,
        username: _username,
        featureName: 'Multijoueur en ligne',
        accessType: 'PREMIUM',
      ).then((requested) {
        if (requested) {
          _loadSubscriptionStatus();
        }
      });
      return;
    }

    if (!_isServerOnline) {
      _showServerErrorDialog();
      return;
    }

    if (_username.isEmpty) {
      _showErrorDialog('Veuillez entrer un nom de joueur');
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
            const Text(
              'Rejoindre une partie',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Entrez l\'ID de la partie :',
              style: TextStyle(color: Colors.white70),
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
            child: const Text(
              'Annuler',
              style: TextStyle(color: Color(0xFF00CED1)),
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
            child: const Text('Rejoindre'),
          ),
        ],
      ),
    );
  }

  /// Rejoindre une partie existante
  void _joinGame(String gameId) async {
    if (gameId.isEmpty) {
      _showErrorDialog('Veuillez entrer un ID de partie');
      return;
    }

    if (!_isServerOnline) {
      _showServerErrorDialog();
      return;
    }

    final selectedTime = await _showTimerSelectionDialog();
    if (selectedTime == null || !mounted) return;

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
            timePerPlayerMinutes: selectedTime,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showErrorDialog('Impossible de rejoindre la partie :\n$e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Créer une partie contre IA
  void _createAIGame() async {
    if (_username.isEmpty) {
      _showErrorDialog('Veuillez entrer un nom de joueur');
      return;
    }

    final selectedLevel = await _showAILevelSelectionDialog();
    if (selectedLevel == null) return;

    final selectedColor = await _showColorSelectionDialog();
    if (selectedColor == null) return;

    final timeMinutes = await _showTimerSelectionDialog();
    if (!mounted) return;

    // 🎯 CORRECTION DU BUG : Obtenir le nom du niveau pour l'affichage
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
          aiLevel: selectedLevel, // ✅ FIX: Passer le niveau IA
          opponentName: 'IA $levelName', // ✅ FIX: Nom correct avec niveau
          timePerPlayerMinutes: timeMinutes,
        ),
      ),
    );
  }

  /// 🎯 NOUVELLE FONCTION : Obtenir le nom du niveau IA
  String _getAILevelName(int level) {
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
        return 'Niveau $level';
    }
  }

  /// Dialog de sélection du niveau IA
  Future<int?> _showAILevelSelectionDialog() async {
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
            const Text(
              'Choisissez le niveau IA',
              style: TextStyle(color: Colors.white),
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
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                          color: Color(0xFF00CED1), size: 18),
                      const SizedBox(width: 8),
                      const Expanded(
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
              _buildAILevelOption(
                  context, 1, 'Débutant', 'ELO ~800 - Pour débuter', true),
              _buildAILevelOption(
                  context, 2, 'Facile', 'ELO ~1200 - Apprentissage', true),
              _buildAILevelOption(
                  context, 3, 'Moyen', 'ELO ~1400 - Intermédiaire', !isFree),
              _buildAILevelOption(
                  context, 4, 'Difficile', 'ELO ~1600 - Avancé', !isFree),
              _buildAILevelOption(
                  context, 5, 'Expert', 'ELO ~1700+ - Champion', !isFree),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler',
                style: TextStyle(color: Color(0xFF00CED1))),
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
            : () {
                Navigator.pop(context);
                showPremiumRequestDialog(
                  context,
                  username: _username,
                  featureName: 'IA Niveau $name',
                  accessType: 'PREMIUM',
                ).then((requested) {
                  if (requested) {
                    _loadSubscriptionStatus();
                  }
                });
              },
      ),
    );
  }

  /// Dialog de sélection de couleur
  Future<String?> _showColorSelectionDialog() async {
    return await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.palette, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            const Text(
              'Choisissez votre couleur',
              style: TextStyle(color: Colors.white),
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
                title: const Text(
                  'Blancs',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                subtitle: const Text(
                  'Vous commencez ♔',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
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
                title: const Text(
                  'Noirs',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                subtitle: const Text(
                  'L\'IA commence ♚',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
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
            child: const Text('Annuler',
                style: TextStyle(color: Color(0xFF00CED1))),
          ),
        ],
      ),
    );
  }

  /// Ouvrir le manuel PDF
  Future<void> _openManual() async {
    try {
      if (kIsWeb) {
        html.window.open('assets/documents/Guides_des_Echecs.pdf', '_blank');
      } else {
        if (Platform.isAndroid) {
          final status = await Permission.storage.request();
          if (!status.isGranted) {
            _showErrorDialog('Permission de stockage refusée');
            return;
          }
        }

        final byteData =
            await rootBundle.load('assets/documents/Guides_des_Echecs.pdf');
        final tempDir = await getTemporaryDirectory();
        final tempPath = '${tempDir.path}/Guides_des_Echecs.pdf';
        final file = File(tempPath);
        await file.writeAsBytes(byteData.buffer.asUint8List());

        final result = await OpenFile.open(tempPath);

        if (result.type != ResultType.done) {
          _showErrorDialog('Impossible d\'ouvrir le PDF');
        }
      }
    } catch (e) {
      _showErrorDialog('Erreur: $e');
    }
  }

  /// Dialog d'affichage de l'ID de partie créée
  Future<void> _showGameIdDialog(int gameId) async {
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
            const Text(
              'Partie créée !',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Votre partie a été créée avec succès !',
              style: TextStyle(fontSize: 16, color: Colors.white70),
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
                  const Text(
                    'ID de la partie :',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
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
                            const SnackBar(
                              content:
                                  Text('✅ ID copié dans le presse-papier !'),
                              backgroundColor: Colors.green,
                              duration: Duration(seconds: 2),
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
                  const Expanded(
                    child: Text(
                      'Partagez cet ID avec votre adversaire pour qu\'il puisse rejoindre la partie.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF00CED1)),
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
            label: const Text('Compris !'),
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
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning, color: Color(0xFFFFD700)),
            const SizedBox(width: 10),
            const Text(
              'Serveur hors ligne',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Le serveur Django n\'est pas démarré.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 10),
            const Text(
              'Pour démarrer le serveur :',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            const Text('1. Ouvrez un terminal',
                style: TextStyle(color: Color(0xFF00CED1))),
            const Text('2. cd chess_backend',
                style: TextStyle(color: Color(0xFF00CED1))),
            const Text('3. python manage.py runserver',
                style: TextStyle(color: Color(0xFF00CED1))),
            const SizedBox(height: 10),
            const Text(
              'Le mode hors ligne et contre IA restent disponibles.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('OK', style: TextStyle(color: Color(0xFF00CED1))),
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
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.error, color: Colors.red),
            const SizedBox(width: 10),
            const Text('Erreur', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: Color(0xFF00CED1))),
          ),
        ],
      ),
    );
  }

  /// Widget de statut Premium dans l'AppBar
  Widget _buildPremiumStatusWidget() {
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

  /// Widget pour un nom de dédicace
  Widget _buildDedicationName(String name) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Text(
        name,
        style: const TextStyle(
          color: Color(0xFF39FF14), // Vert phosphorescent
          fontSize: 8,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.5,
          shadows: [
            Shadow(
              color: Color(0xFF39FF14),
              blurRadius: 4,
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          transform: Matrix4.identity()
            ..scale(isHovered ? 1.05 : 1.0)
            ..rotateZ(isHovered ? 0.01 : 0),
          child: Stack(
            children: [
              // Forme hexagonale avec glassmorphisme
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
                              Colors.white.withOpacity(0.1),
                              Colors.white.withOpacity(0.05),
                            ]
                          : [
                              Colors.grey.withOpacity(0.1),
                              Colors.grey.withOpacity(0.05),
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

              // Contenu
              ClipPath(
                clipper: HexagonClipper(),
                child: Container(
                  height: 140,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Icône avec effet de glow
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

                      // Titre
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

                      // Sous-titre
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
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            // Logo au lieu du texte "Lobby"
            Image.asset(
              'assets/images/logo.png',
              height: 40,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.emoji_events,
                    color: Color(0xFFFFD700), size: 40);
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        actions: [
          _buildPremiumStatusWidget(),
          const SizedBox(width: 16),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/backgroundyl.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          // Overlay sombre pour améliorer la lisibilité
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
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // En-tête avec nom d'utilisateur - Glassmorphisme
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.1),
                          Colors.white.withOpacity(0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFFFD700).withOpacity(0.3),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Row(
                          children: [
                            ScaleTransition(
                              scale: _pulseAnimation,
                              child: CircleAvatar(
                                backgroundColor:
                                    const Color(0xFFFFD700).withOpacity(0.3),
                                child: Text(
                                  _username.isNotEmpty
                                      ? _username[0].toUpperCase()
                                      : 'J',
                                  style: const TextStyle(
                                    color: Color(0xFFFFD700),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bienvenue, $_username',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (_subscriptionStatus != null)
                                    Text(
                                      _subscriptionStatus!.isPremium
                                          ? '💎 Accès Premium'
                                          : '⭐ Version Gratuite',
                                      style: TextStyle(
                                        color: _subscriptionStatus!.isPremium
                                            ? const Color(0xFFFFD700)
                                            : const Color(0xFF00CED1),
                                        fontSize: 12,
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
                  const SizedBox(height: 16),

                  // Signature "Créé par Ossiny Bernard"
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF00CED1).withOpacity(0.2),
                          const Color(0xFF9c88ff).withOpacity(0.2),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF00CED1).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.code,
                          color: Color(0xFF00CED1),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Créé par Ossiny Bernard',
                          style: TextStyle(
                            color: Color(0xFF00CED1),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Options de jeu en grille hexagonale
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 20,
                          runSpacing: 20,
                          alignment: WrapAlignment.center,
                          children: [
                            SizedBox(
                              width: 160,
                              child: _buildHexagonButton(
                                title: 'Jouer vs IA',
                                subtitle: 'Entraînez-vous',
                                icon: Icons.psychology,
                                color: const Color(0xFF00CED1),
                                onTap: _createAIGame,
                                isHovered: _hoverIA,
                                onHover: (hover) =>
                                    setState(() => _hoverIA = hover),
                              ),
                            ),
                            SizedBox(
                              width: 160,
                              child: _buildHexagonButton(
                                title: 'Créer partie',
                                subtitle: 'En ligne',
                                icon: Icons.add_circle,
                                color: const Color(0xFFFFD700),
                                onTap: _createOnlineGame,
                                isHovered: _hoverCreate,
                                onHover: (hover) =>
                                    setState(() => _hoverCreate = hover),
                                isPremiumFeature:
                                    _subscriptionStatus?.isFree ?? true,
                              ),
                            ),
                            SizedBox(
                              width: 160,
                              child: _buildHexagonButton(
                                title: 'Rejoindre',
                                subtitle: 'Avec ID',
                                icon: Icons.login,
                                color: const Color(0xFF9c88ff),
                                onTap: _joinGameDialog,
                                isHovered: _hoverJoin,
                                onHover: (hover) =>
                                    setState(() => _hoverJoin = hover),
                                isPremiumFeature:
                                    _subscriptionStatus?.isFree ?? true,
                              ),
                            ),
                            SizedBox(
                              width: 160,
                              child: _buildHexagonButton(
                                title: 'Guide PDF',
                                subtitle: 'Règles & stratégies',
                                icon: Icons.book,
                                color: const Color(0xFF32cd32),
                                onTap: _openManual,
                                isHovered: _hoverManual,
                                onHover: (hover) =>
                                    setState(() => _hoverManual = hover),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Footer avec chargement
                  if (_isLoading)
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          ScaleTransition(
                            scale: _pulseAnimation,
                            child: const CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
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
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Dédicaces en vert phosphorescent
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildDedicationName('Claude'),
                              _buildDedicationName('Oliver'),
                              _buildDedicationName('Lily'),
                              _buildDedicationName('Yami'),
                              _buildDedicationName('Sylvie'),
                              _buildDedicationName('Lori-Anne'),
                            ],
                          ),
                          const SizedBox(width: 16),
                          // Logo et nom
                          Image.asset(
                            'assets/images/logo.png',
                            height: 30,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.emoji_events,
                                color: Colors.white54,
                                size: 30,
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'QueenChessMeta ${DateTime.now().year}',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 12,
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
      ),
    );
  }
}

/// Clipper personnalisé pour forme hexagonale
class HexagonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;

    // Hexagone horizontal allongé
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
