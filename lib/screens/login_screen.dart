import '../config/api_config.dart';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'lobby_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _usernameController = TextEditingController();
  bool _isHoveringAbout = false;
  late AnimationController _logoController;
  late AnimationController _buttonController;
  late Animation<double> _logoAnimation;
  late Animation<double> _buttonAnimation;

  @override
  void initState() {
    super.initState();

    // Animation pour le logo
    _logoController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    // Animation pour le bouton À propos
    _buttonController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );

    _buttonAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _buttonController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    _buttonController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: BoxConstraints(maxWidth: 600, maxHeight: 700),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1a1a2e).withOpacity(0.95),
                      Color(0xFF16213e).withOpacity(0.95),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Color(0xFFFFD700).withOpacity(0.3),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFFFFD700).withOpacity(0.2),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Color(0xFFFFD700).withOpacity(0.3),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Center(
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 100,
                            height: 100,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      SizedBox(height: 20),

                      // Titre
                      ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: [Color(0xFFFFD700), Color(0xFF00CED1)],
                        ).createShader(bounds),
                        child: Text(
                          'Présentation du Jeu d\'Échecs',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: 24),

                      // Contenu
                      _buildSection(
                        icon: Icons.rocket_launch,
                        title: 'À propos du projet',
                        content:
                            'Tout a commencé à Montréal, avec une idée qui semblait irréalisable : créer un jeu d\'échecs en ligne, en français, accessible à tous. En apprenant à programmer avec Python, le créateur a découvert qu\'il était possible de transformer cette vision en réalité. Grâce à la maîtrise de technologies comme Flutter et Django, il a développé une plateforme complète, intuitive et éducative.',
                      ),

                      _buildSection(
                        icon: Icons.school,
                        title: 'Une aventure éducative',
                        content:
                            'Ce jeu d\'échecs n\'est pas seulement un divertissement. Il a été conçu comme un véritable outil pédagogique avec :\n\n• Un guide PDF en français pour apprendre les bases\n• Des cours interactifs pour progresser étape par étape\n• Une IA avec 5 niveaux de difficulté\n• Un mode multijoueur mondial',
                      ),

                      _buildSection(
                        icon: Icons.people,
                        title: 'Une communauté en mouvement',
                        content:
                            'Le projet a déjà conquis des enfants au Canada, aux États-Unis, en Italie et en Haïti. Claude, le fils du créateur, a terminé deuxième dans une compétition scolaire au Canada. Une amie cubaine, ancienne championne nationale, a adopté le logo comme photo de profil WhatsApp.',
                      ),

                      _buildSection(
                        icon: Icons.diamond,
                        title: 'Vers une révolution métaverse',
                        content:
                            'Ce jeu sera transformé d\'une manière que personne ne peut encore imaginer pour s\'adapter au métaverse avec une originalité sans précédent. L\'expérience des échecs franchira les frontières du traditionnel pour offrir une immersion innovante.',
                      ),

                      SizedBox(height: 20),

                      // Footer
                      Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Color(0xFFFFD700).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Color(0xFFFFD700).withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          '✨ C\'est une aventure humaine, technologique et éducative qui ne fait que commencer. ✨',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFFFFD700),
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      SizedBox(height: 20),

                      // Bouton fermer
                      ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close),
                        label: Text('Fermer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFFFFD700),
                          foregroundColor: Color(0xFF1a1a2e),
                          padding: EdgeInsets.symmetric(
                              horizontal: 32, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 20),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFF16213e).withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Color(0xFF00CED1).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Color(0xFF00CED1).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Color(0xFF00CED1), size: 20),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFD700),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withOpacity(0.9),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // 🔥 CORRECTION FINALE - Utilise get-or-create au lieu de get
  void _login() async {
    if (_usernameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Veuillez entrer un nom d\'utilisateur'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final username = _usernameController.text.trim();

    try {
      print('\n${'=' * 60}');
      print('🔐 [LOGIN] Connexion pour: $username');
      print('=' * 60);

      // ✅ UTILISE get-or-create - NE RECRÉE JAMAIS UN PROFIL EXISTANT
      final response = await http.post(
        Uri.parse(
            '${ApiConfig.baseUrl}/api/game/profiles/get-or-create/'), // ← Ajoute les ()
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({'username': username}),
      );

      print('📊 [LOGIN] Status: ${response.statusCode}');
      print('📄 [LOGIN] Response: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        final subscriptionType = data['subscription_type'];
        final subscriptionActive = data['subscription_active'];
        final canMultiplayer = data['can_multiplayer'];
        final canLessons = data['can_lessons'];
        final created = data['created'];

        print('✅ [LOGIN] Profil chargé !');
        print('   Username: $username');
        print('   Subscription: $subscriptionType');
        print('   Active: $subscriptionActive');
        print('   Can Multiplayer: $canMultiplayer');
        print('   Can Lessons: $canLessons');
        print('   Nouveau profil: $created');
        print('=' * 60 + '\n');

        // ✅ Naviguer vers le Lobby
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => LobbyScreen(
              username: username,
            ),
          ),
        );
      } else {
        print('❌ [LOGIN] Erreur: ${response.statusCode}');
        print('❌ Body: ${response.body}');
        print('=' * 60 + '\n');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de connexion au serveur'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('❌ [LOGIN] Exception: $e');
      print('=' * 60 + '\n');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible de se connecter au serveur'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/background.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1a1a2e).withOpacity(0.9),
                  Color(0xFF16213e).withOpacity(0.95),
                ],
              ),
            ),
          ),

          // Bouton À propos (en haut à droite)
          Positioned(
            top: 40,
            right: 20,
            child: MouseRegion(
              onEnter: (_) {
                setState(() => _isHoveringAbout = true);
                _buttonController.forward();
              },
              onExit: (_) {
                setState(() => _isHoveringAbout = false);
                _buttonController.reverse();
              },
              child: ScaleTransition(
                scale: _buttonAnimation,
                child: GestureDetector(
                  onTap: _showAboutDialog,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _isHoveringAbout
                            ? [Color(0xFFFFD700), Color(0xFF00CED1)]
                            : [
                                Color(0xFFFFD700).withOpacity(0.8),
                                Color(0xFF00CED1).withOpacity(0.8)
                              ],
                      ),
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: _isHoveringAbout
                              ? Color(0xFFFFD700).withOpacity(0.5)
                              : Color(0xFFFFD700).withOpacity(0.3),
                          blurRadius: _isHoveringAbout ? 20 : 10,
                          spreadRadius: _isHoveringAbout ? 2 : 0,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Color(0xFF1a1a2e),
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'À propos',
                          style: TextStyle(
                            color: Color(0xFF1a1a2e),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Contenu principal
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo animé
                    ScaleTransition(
                      scale: _logoAnimation,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Color(0xFFFFD700).withOpacity(0.3),
                              Color(0xFF00CED1).withOpacity(0.1),
                              Colors.transparent,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0xFFFFD700).withOpacity(0.3),
                              blurRadius: 50,
                              spreadRadius: 10,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 180,
                            height: 180,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: 30),

                    // Titre avec effet glassmorphisme
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.1),
                                Colors.white.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) => LinearGradient(
                                  colors: [
                                    Color(0xFFFFD700),
                                    Color(0xFF00CED1)
                                  ],
                                ).createShader(bounds),
                                child: Text(
                                  'Jeu d\'Échecs',
                                  style: TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                '✨ Créé par Ossiny Bernard ✨',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFFFFD700),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: 40),

                    // Carte de connexion avec glassmorphisme
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                        child: Container(
                          constraints: BoxConstraints(maxWidth: 400),
                          padding: EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.white.withOpacity(0.15),
                                Colors.white.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Color(0xFFFFD700).withOpacity(0.3),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 20,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Bienvenue',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Entrez votre nom pour commencer',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white70,
                                ),
                                textAlign: TextAlign.center,
                              ),

                              SizedBox(height: 30),

                              // Champ de texte
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Color(0xFF00CED1).withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: TextField(
                                  controller: _usernameController,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Votre nom',
                                    hintStyle: TextStyle(
                                      color: Colors.white54,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.person,
                                      color: Color(0xFF00CED1),
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 16,
                                    ),
                                  ),
                                  onSubmitted: (_) => _login(),
                                ),
                              ),

                              SizedBox(height: 24),

                              // Bouton de connexion
                              Container(
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFFFFD700),
                                      Color(0xFF00CED1),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0xFFFFD700).withOpacity(0.4),
                                      blurRadius: 15,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _login,
                                    borderRadius: BorderRadius.circular(16),
                                    child: Center(
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Commencer',
                                            style: TextStyle(
                                              color: Color(0xFF1a1a2e),
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(width: 8),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            color: Color(0xFF1a1a2e),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: 30),

                    // Footer
                    Text(
                      '© 2025 Ossiny Bernard - Tous droits réservés',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
