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
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  void _showAboutDialog() {
    print('🔍 [DEBUG] _showAboutDialog appelé - DÉBUT');

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _AboutPage(),
      ),
    );

    print('🔍 [DEBUG] Navigation lancée');
  }

  void _login() async {
    if (_usernameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('⚠️ Veuillez entrer un nom d\'utilisateur'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    final username = _usernameController.text.trim();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/game/profiles/get-or-create/'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json'
        },
        body: json.encode({'username': username}),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => LobbyScreen(username: username)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Erreur de connexion au serveur'),
              backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Impossible de se connecter au serveur'),
            backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF1a1a2e), // ✅ FIX ZONE GRISE
        child: Stack(
          children: [
            // ========== ARRIÈRE-PLAN ==========
            Container(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/background.png'),
                  fit: BoxFit.cover,
                  onError: (exception, stackTrace) =>
                      print('Erreur chargement background: $exception'),
                ),
              ),
            ),

            // ========== GRADIENT PAR-DESSUS ==========
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF1a1a2e).withOpacity(0.9),
                    Color(0xFF16213e).withOpacity(0.95)
                  ],
                ),
              ),
            ),

            // ========== CONTENU PRINCIPAL ==========
            Positioned.fill(
              child: SafeArea(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.of(context).size.height -
                          MediaQuery.of(context).padding.top -
                          MediaQuery.of(context).padding.bottom -
                          48,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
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
                                    spreadRadius: 10)
                              ],
                            ),
                            child: Center(
                              child: Image.asset('assets/images/logo.png',
                                  width: 180, height: 180, fit: BoxFit.contain),
                            ),
                          ),
                        ),
                        SizedBox(height: 30),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  Colors.white.withOpacity(0.1),
                                  Colors.white.withOpacity(0.05)
                                ]),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.2),
                                    width: 1.5),
                              ),
                              child: Column(
                                children: [
                                  ShaderMask(
                                    shaderCallback: (bounds) => LinearGradient(
                                        colors: [
                                          Color(0xFFFFD700),
                                          Color(0xFF00CED1)
                                        ]).createShader(bounds),
                                    child: Text('Jeu d\'Échecs',
                                        style: TextStyle(
                                            fontSize: 36,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            letterSpacing: 2)),
                                  ),
                                  SizedBox(height: 8),
                                  Text('✨ Créé par Ossiny Bernard ✨',
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFFFFD700),
                                          fontStyle: FontStyle.italic)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 40),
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
                                    Colors.white.withOpacity(0.05)
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: Color(0xFFFFD700).withOpacity(0.3),
                                    width: 2),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 20,
                                      offset: Offset(0, 10))
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text('Bienvenue',
                                      style: TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white),
                                      textAlign: TextAlign.center),
                                  SizedBox(height: 8),
                                  Text('Entrez votre nom pour commencer',
                                      style: TextStyle(
                                          fontSize: 14, color: Colors.white70),
                                      textAlign: TextAlign.center),
                                  SizedBox(height: 30),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: Color(0xFF00CED1)
                                              .withOpacity(0.3),
                                          width: 1),
                                    ),
                                    child: TextField(
                                      controller: _usernameController,
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 16),
                                      decoration: InputDecoration(
                                        hintText: 'Votre nom',
                                        hintStyle:
                                            TextStyle(color: Colors.white54),
                                        prefixIcon: Icon(Icons.person,
                                            color: Color(0xFF00CED1)),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 16),
                                      ),
                                      onSubmitted: (_) => _login(),
                                    ),
                                  ),
                                  SizedBox(height: 24),
                                  Container(
                                    height: 56,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(colors: [
                                        Color(0xFFFFD700),
                                        Color(0xFF00CED1)
                                      ]),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                            color: Color(0xFFFFD700)
                                                .withOpacity(0.4),
                                            blurRadius: 15,
                                            spreadRadius: 2)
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
                                              Text('Commencer',
                                                  style: TextStyle(
                                                      color: Color(0xFF1a1a2e),
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              SizedBox(width: 8),
                                              Icon(Icons.arrow_forward_rounded,
                                                  color: Color(0xFF1a1a2e)),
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
                        Text('© 2025 Ossiny Bernard - Tous droits réservés',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 🔥 BOUTON "À PROPOS" - MAINTENANT AU-DESSUS DE TOUT LE RESTE! 🔥
            Positioned(
              top: 40,
              right: 20,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    print('🔍 [DEBUG] Bouton À propos cliqué!');
                    _showAboutDialog();
                  },
                  borderRadius: BorderRadius.circular(25),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [Color(0xFFFFD700), Color(0xFF00CED1)]),
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                            color: Color(0xFFFFD700).withOpacity(0.4),
                            blurRadius: 15,
                            spreadRadius: 2),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.info_outline_rounded,
                            color: Color(0xFF1a1a2e), size: 20),
                        SizedBox(width: 8),
                        Text('À propos',
                            style: TextStyle(
                                color: Color(0xFF1a1a2e),
                                fontWeight: FontWeight.bold,
                                fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 🔥 PAGE SÉPARÉE POUR "À PROPOS"
class _AboutPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF1a1a2e),
      appBar: AppBar(
        title: Text('À propos du Jeu d\'Échecs'),
        backgroundColor: Color(0xFF16213e),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF1a1a2e), // ✅ FIX ZONE GRISE
        child: ListView(
          padding: EdgeInsets.all(20),
          children: [
            _buildSection(
              '🚀 À propos du projet',
              'Tout a commencé à Montréal, avec une idée qui semblait irréalisable : programmer un jeu d\'échecs en ligne, en français, accessible à tous. En apprenant à coder avec Python, l\'inventeur (il y aura une originalité bientôt) a découvert qu\'il était possible de transformer cette vision en réalité. Grâce à la maîtrise de technologies telles que Flutter et Django, entre autres, il a développé une plateforme complète, intuitive et éducative.',
            ),
            _buildSection(
              '📚 Une aventure éducative',
              'Ce jeu d\'échecs n\'est pas seulement un divertissement. Il a été conçu comme un véritable outil pédagogique. Il propose :\n\n• Un guide PDF en français pour apprendre les bases des échecs\n• Des cours interactifs pour progresser étape par étape (c\'est pour bientôt)\n• Une intelligence artificielle avec 5 niveaux de difficulté, adaptée à tous les âges\n• Un mode multijoueur pour jouer avec des amis ou des adversaires du monde entier',
            ),
            _buildSection(
              '👥 Une communauté en mouvement',
              'Le projet a déjà conquis des enfants en Haïti, au Canada, aux États-Unis et en Italie. Le fils de l\'auteur, Claude, a terminé deuxième lors d\'une compétition dans son école au Canada, preuve de l\'impact éducatif du jeu. L\'ancienne championne nationale d\'échecs de l\'école primaire à La Havane, une amie de longue date aujourd\'hui installée en Italie, a été très enthousiasmée par la présentation du jeu. Ces histoires montrent que ce projet rassemble une véritable communauté autour des échecs.',
            ),
            _buildSection(
              '⭐ Une vision pour l\'avenir',
              'Ce jeu vise à devenir une référence éducative en Haïti et dans le monde. L\'objectif est d\'introduire les échecs dans les écoles, d\'organiser des tournois inter-écoles et d\'accompagner les champions afin qu\'ils intègrent les grands clubs d\'échecs internationaux, c\'est-à-dire de créer une véritable plateforme où chaque participant peut apprendre, progresser et célébrer ses victoires.',
            ),
            _buildSection(
              '💎 Vers une révolution métaverse',
              '« Sa a se chay la, troket la dèyè. » Ce jeu sera transformé d\'une manière que personne ne peut encore imaginer pour s\'adapter au métaverse avec une originalité sans précédent. L\'expérience des échecs franchira les frontières du traditionnel pour offrir une immersion innovante, où chaque partie deviendra une aventure unique dans un univers virtuel révolutionnaire.',
            ),
            SizedBox(height: 20),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFFFFD700).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Color(0xFFFFD700).withOpacity(0.3)),
              ),
              child: Text(
                '✨ C\'est une aventure humaine, technologique et éducative qui ne fait que commencer. ✨',
                style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFFFFD700),
                    fontStyle: FontStyle.italic),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Container(
      margin: EdgeInsets.only(bottom: 20),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFF16213e).withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFF00CED1).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFFD700))),
          SizedBox(height: 12),
          Text(content,
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.9),
                  height: 1.5)),
        ],
      ),
    );
  }
}
