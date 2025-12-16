import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/game_service.dart';
import 'game_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  String _username = 'Joueur${DateTime.now().millisecondsSinceEpoch % 1000}';
  bool _isLoading = false;
  bool _isTestingConnection = false;
  bool _isServerOnline = false;
  int? _selectedTimeMinutes;

  // États pour suivre le hover sur chaque bouton
  bool _hoverIA = false;
  bool _hoverCreate = false;
  bool _hoverJoin = false;

  @override
  void initState() {
    super.initState();
    _checkServerStatus();
  }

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

  Future<int?> _showTimerSelectionDialog() async {
    return await showDialog<int?>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: Row(
          children: [
            Icon(Icons.timer, color: Color(0xFFFFD700)),
            SizedBox(width: 10),
            Text(
              'Choisir le temps de jeu',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Sélectionnez la durée pour chaque joueur:',
                style: TextStyle(fontSize: 14, color: Colors.white70),
              ),
              SizedBox(height: 20),
              _buildTimeOption(context, 3, '3 minutes', 'Blitz rapide ⚡'),
              _buildTimeOption(context, 5, '5 minutes', 'Blitz standard'),
              _buildTimeOption(context, 10, '10 minutes', 'Rapide 🎯'),
              _buildTimeOption(context, 15, '15 minutes', 'Classique'),
              _buildTimeOption(context, 30, '30 minutes', 'Longue partie ♟️'),
              Divider(height: 30, color: Colors.white24),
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
            child: Text('Annuler', style: TextStyle(color: Color(0xFF00CED1))),
          ),
        ],
      ),
    );
  }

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
      color: const Color(0xFF16213e),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Color(0xFFFFD700).withOpacity(0.3)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isUnlimited
                ? Color(0xFF00CED1).withOpacity(0.2)
                : Color(0xFFFFD700).withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isUnlimited ? Icons.all_inclusive : Icons.timer,
            color: isUnlimited ? Color(0xFF00CED1) : Color(0xFFFFD700),
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: Colors.white70),
        ),
        trailing: Icon(Icons.chevron_right, color: Color(0xFFFFD700)),
        onTap: () => Navigator.pop(context, minutes),
      ),
    );
  }

  Future<void> _showGameIdDialog(int gameId) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: Row(
          children: [
            Icon(Icons.celebration, color: Color(0xFF00CED1)),
            SizedBox(width: 10),
            Text(
              'Partie créée !',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Votre partie a été créée avec succès !',
              style: TextStyle(fontSize: 16, color: Colors.white70),
            ),
            SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFFFFD700).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Color(0xFFFFD700), width: 2),
              ),
              child: Column(
                children: [
                  Text(
                    'ID de la partie :',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF00CED1),
                    ),
                  ),
                  SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$gameId',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700),
                        ),
                      ),
                      SizedBox(width: 12),
                      IconButton(
                        icon: Icon(Icons.copy, color: Color(0xFFFFD700)),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: '$gameId'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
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
            SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Color(0xFF00CED1).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Color(0xFF00CED1), size: 20),
                  SizedBox(width: 8),
                  Expanded(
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
            icon: Icon(Icons.check),
            label: Text('Compris !'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFFFD700),
              foregroundColor: Color(0xFF1a1a2e),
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

  void _createOnlineGame() async {
    if (!_isServerOnline) {
      await _showServerErrorDialog();
      return;
    }

    if (_username.isEmpty) {
      _showErrorDialog('Veuillez entrer un nom de joueur');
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

  Future<void> _showServerErrorDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: Row(
          children: [
            Icon(Icons.warning, color: Color(0xFFFFD700)),
            SizedBox(width: 10),
            Text(
              'Serveur hors ligne',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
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
            Text(
              '1. Ouvrez un terminal',
              style: TextStyle(color: Color(0xFF00CED1)),
            ),
            Text(
              '2. cd chess_backend',
              style: TextStyle(color: Color(0xFF00CED1)),
            ),
            Text(
              '3. python manage.py runserver',
              style: TextStyle(color: Color(0xFF00CED1)),
            ),
            SizedBox(height: 10),
            Text(
              'Le mode hors ligne et contre IA restent disponibles.',
              style: TextStyle(
                color: Colors.white70,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'OK',
              style: TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFFFD700),
              foregroundColor: Color(0xFF1a1a2e),
            ),
            child: Text('Réessayer'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _checkServerStatus();
    }
  }

  void _joinGameDialog() {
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
        backgroundColor: const Color(0xFF1a1a2e),
        title: Row(
          children: [
            Icon(Icons.login, color: Color(0xFF00CED1)),
            SizedBox(width: 10),
            Text(
              'Rejoindre une partie',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Entrez l\'ID de la partie :',
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 15),
            TextField(
              controller: gameIdController,
              decoration: InputDecoration(
                hintText: 'Ex: 42',
                hintStyle: TextStyle(color: Colors.white54),
                prefixIcon: Icon(Icons.numbers, color: Color(0xFFFFD700)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Color(0xFFFFD700)),
                ),
                filled: true,
                fillColor: Color(0xFF16213e),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Color(0xFF00CED1)),
                ),
              ),
              style: TextStyle(color: Colors.white),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 10),
            Text(
              'Nom du joueur: $_username',
              style: TextStyle(color: Color(0xFF00CED1), fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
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
              backgroundColor: Color(0xFFFFD700),
              foregroundColor: Color(0xFF1a1a2e),
            ),
            child: Text('Rejoindre'),
          ),
        ],
      ),
    );
  }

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

  void _createAIGame() async {
    if (_username.isEmpty) {
      _showErrorDialog('Veuillez entrer un nom de joueur');
      return;
    }

    final timeMinutes = await _showTimerSelectionDialog();
    if (!mounted) return;

    final gameId = DateTime.now().millisecondsSinceEpoch;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GameScreen(
          gameId: gameId,
          playerId: 1,
          username: _username,
          color: 'white',
          isOnline: false,
          vsAI: true,
          opponentName: 'IA Échecs',
          timePerPlayerMinutes: timeMinutes,
        ),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red[300]),
            SizedBox(width: 10),
            Text(
              'Erreur',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Text(
          message,
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'OK',
              style: TextStyle(color: Color(0xFF00CED1)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // BACKGROUND PYRAMIDE
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/background.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // CONTENU PRINCIPAL avec fond semi-transparent
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1a1a2e).withOpacity(0.85),
                  Color(0xFF16213e).withOpacity(0.90),
                ],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // SECTION LOGO AGRANDIE
                      Center(
                        child: Column(
                          children: [
                            // LOGO PNG agranди (220x220 pixels pour mieux lire)
                            Container(
                              width: 220,
                              height: 220,
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                            SizedBox(height: 12),
                            // DÉDICACE ÉLÉGANTE
                            Column(
                              children: [
                                Text(
                                  'Avec tout mon amour pour',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white70,
                                    fontFamily: 'Georgia',
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Claude • Oliver • Sylvie',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Color(0xFF00FF41), // Vert fluorescent
                                    fontFamily: 'Courier New',
                                    letterSpacing: 1.2,
                                    shadows: [
                                      Shadow(
                                        color:
                                            Color(0xFF00FF41).withOpacity(0.5),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Lori-Anne • Yami • Lily',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Color(0xFF00FF41), // Vert fluorescent
                                    fontFamily: 'Courier New',
                                    letterSpacing: 1.2,
                                    shadows: [
                                      Shadow(
                                        color:
                                            Color(0xFF00FF41).withOpacity(0.5),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 16),

                      // Header avec statut serveur
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '✨ Créé par Ossiny Bernard ✨',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFFFD700),
                                    fontFamily: 'Courier New',
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Bienvenue, $_username',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF00CED1),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _isServerOnline
                                  ? Colors.green.withOpacity(0.15)
                                  : Colors.red.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color:
                                    _isServerOnline ? Colors.green : Colors.red,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _isServerOnline ? Icons.wifi : Icons.wifi_off,
                                  size: 14,
                                  color: _isServerOnline
                                      ? Colors.green
                                      : Colors.red,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  _isServerOnline ? 'En ligne' : 'Hors ligne',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: _isServerOnline
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // Champ nom joueur
                      SizedBox(height: 16),
                      Card(
                        color: Color(0xFF16213e),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                              color: Color(0xFFFFD700).withOpacity(0.3)),
                        ),
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.person, color: Color(0xFF00CED1)),
                              SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  decoration: InputDecoration.collapsed(
                                    hintText: 'Votre nom de joueur',
                                    hintStyle: TextStyle(color: Colors.white54),
                                  ),
                                  onChanged: (value) => setState(() {
                                    _username =
                                        value.isNotEmpty ? value : 'Joueur';
                                  }),
                                  controller:
                                      TextEditingController(text: _username),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              if (_username.isNotEmpty)
                                Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                  size: 18,
                                ),
                            ],
                          ),
                        ),
                      ),

                      // SECTION DES 3 BOUTONS HORIZONTAUX
                      SizedBox(height: 20),

                      // TITRE
                      Center(
                        child: Text(
                          'CHOISISSEZ VOTRE MODE DE JEU',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFFD700),
                            letterSpacing: 1,
                          ),
                        ),
                      ),

                      SizedBox(height: 12),

                      // LES 3 BOUTONS
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildAnimatedButton(
                              icon: Icons.smart_toy_rounded,
                              title: 'VS IA',
                              subtitle: '5 niveaux',
                              color: Colors.purple,
                              onTap: _createAIGame,
                              isLoading: _isLoading,
                              hoverState: _hoverIA,
                              onHoverChanged: (value) {
                                setState(() => _hoverIA = value);
                              },
                            ),
                            SizedBox(width: 8),
                            _buildAnimatedButton(
                              icon: Icons.add_circle_rounded,
                              title: 'CRÉER',
                              subtitle: 'Multijoueur',
                              color: Colors.blue,
                              onTap: _createOnlineGame,
                              isLoading: _isLoading,
                              disabled: !_isServerOnline,
                              hoverState: _hoverCreate,
                              onHoverChanged: (value) {
                                setState(() => _hoverCreate = value);
                              },
                            ),
                            SizedBox(width: 8),
                            _buildAnimatedButton(
                              icon: Icons.login_rounded,
                              title: 'REJOINDRE',
                              subtitle: 'Avec code',
                              color: Colors.orange,
                              onTap: _joinGameDialog,
                              disabled: !_isServerOnline,
                              hoverState: _hoverJoin,
                              onHoverChanged: (value) {
                                setState(() => _hoverJoin = value);
                              },
                            ),
                          ],
                        ),
                      ),

                      // DESCRIPTION
                      SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding:
                            EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                        decoration: BoxDecoration(
                          color: Color(0xFF16213e).withOpacity(0.8),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: Color(0xFFFFD700).withOpacity(0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: Color(0xFF00CED1),
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Options disponibles :',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 6),
                            Text(
                              '• IA : 5 niveaux de difficulté\n'
                              '• Créer : Partie multijoueur en ligne\n'
                              '• Rejoindre : Code de partie requis',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 16),

                      // Panel d'information
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Color(0xFF16213e),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: _isServerOnline
                                ? Color(0xFF00CED1).withOpacity(0.3)
                                : Color(0xFFFFD700).withOpacity(0.3),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        color: _isServerOnline
                                            ? Color(0xFF00CED1)
                                            : Color(0xFFFFD700),
                                        size: 16,
                                      ),
                                      SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          _isServerOnline
                                              ? '✅ Serveur connecté'
                                              : '⚡ Guide de démarrage',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _isServerOnline
                                                ? Color(0xFF00CED1)
                                                : Color(0xFFFFD700),
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '© Ossiny Bernard 2025',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF00CED1).withOpacity(0.6),
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                            if (!_isServerOnline) ...[
                              SizedBox(height: 6),
                              Text(
                                'Pour le multijoueur :\n'
                                '1. Terminal → cd chess_backend\n'
                                '2. python manage.py runserver',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // FONCTION POUR LES BOUTONS AVEC ANIMATIONS
  Widget _buildAnimatedButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    required bool hoverState,
    required ValueChanged<bool> onHoverChanged,
    bool isLoading = false,
    bool disabled = false,
  }) {
    return MouseRegion(
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        onTap: disabled || isLoading ? null : onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          width: 100,
          height: 120,
          transform: Matrix4.identity()
            ..scale(hoverState && !disabled ? 1.05 : 1.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: disabled
                  ? [Colors.grey[700]!, Colors.grey[800]!]
                  : hoverState
                      ? [
                          color.withOpacity(0.95),
                          color.withOpacity(0.7),
                        ]
                      : [
                          color.withOpacity(0.85),
                          color.withOpacity(0.6),
                        ],
            ),
            boxShadow: [
              BoxShadow(
                color: color
                    .withOpacity(disabled ? 0.1 : (hoverState ? 0.4 : 0.25)),
                blurRadius: hoverState ? 15 : 8,
                spreadRadius: hoverState ? 3 : 1,
                offset: Offset(0, hoverState ? 4 : 2),
              ),
              if (hoverState && !disabled)
                BoxShadow(
                  color: Colors.white.withOpacity(0.1),
                  blurRadius: 20,
                  spreadRadius: 1,
                ),
            ],
            border: Border.all(
              color: Colors.white
                  .withOpacity(disabled ? 0.1 : (hoverState ? 0.4 : 0.2)),
              width: hoverState ? 2.0 : 1.0,
            ),
          ),
          child: Stack(
            children: [
              // Effet de brillance sur hover
              if (hoverState && !disabled)
                Positioned(
                  top: -20,
                  left: -20,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withOpacity(0.3),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

              // Contenu principal
              Padding(
                padding: EdgeInsets.all(10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ICÔNE AVEC ANIMATION
                    AnimatedContainer(
                      duration: Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      padding: EdgeInsets.all(hoverState ? 9 : 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(
                            disabled ? 0.1 : (hoverState ? 0.35 : 0.25)),
                        shape: BoxShape.circle,
                        boxShadow: hoverState && !disabled
                            ? [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.2),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: hoverState ? 24 : 22,
                      ),
                    ),

                    SizedBox(height: hoverState ? 8 : 6),

                    // TITRE PRINCIPAL
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: hoverState ? 12 : 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.1,
                        shadows: hoverState && !disabled
                            ? [
                                Shadow(
                                  blurRadius: 4,
                                  color: Colors.white.withOpacity(0.3),
                                  offset: Offset(0, 0),
                                ),
                              ]
                            : null,
                      ),
                    ),

                    SizedBox(height: 2),

                    // SOUS-TITRE
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 8.5,
                        color: Colors.white.withOpacity(0.9),
                        fontStyle: FontStyle.italic,
                      ),
                    ),

                    SizedBox(height: 6),

                    // INDICATEUR AVEC ANIMATION
                    if (isLoading)
                      AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        width: hoverState ? 18 : 14,
                        height: hoverState ? 18 : 14,
                        child: CircularProgressIndicator(
                          strokeWidth: hoverState ? 2.0 : 1.5,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    else if (disabled)
                      Icon(
                        Icons.wifi_off,
                        color: Colors.white.withOpacity(0.6),
                        size: hoverState ? 14 : 12,
                      )
                    else
                      AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        transform: Matrix4.identity()
                          ..translate(hoverState ? 4.0 : 0.0, 0.0),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: hoverState ? 18 : 14,
                        ),
                      ),
                  ],
                ),
              ),

              // Effet de pulsation sur hover
              if (hoverState && !disabled && !isLoading)
                Positioned.fill(
                  child: AnimatedOpacity(
                    duration: Duration(milliseconds: 800),
                    opacity: 0.6,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 2,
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
}
