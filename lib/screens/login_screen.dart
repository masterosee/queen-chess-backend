import '../config/textes.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/api_config.dart';
import '../config/translations.dart';
import '../config/language_provider.dart';
import '../services/auth_service.dart';
import '../widgets/language_selector.dart' show LanguageSelector;
import 'package:flutter/material.dart';
import 'dart:ui';
import 'lobby_screen.dart';
import 'register_screen.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;
  bool _obscurePassword = true;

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
    _passwordController.dispose();
    super.dispose();
  }

  void _showAboutDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _AboutPage(),
      ),
    );
  }

  Future<void> _login() async {
    final languageProvider =
        Provider.of<LanguageProvider>(context, listen: false);
    final lang = languageProvider.currentLanguage;

    if (_usernameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppTranslations.get('enter_username_warning', lang)),
            backgroundColor: Colors.orange),
      );
      return;
    }

    if (_passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppTranslations.get('enter_password_label', lang)),
            backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await _authService.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? tx('Connexion réussie')),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) =>
                LobbyScreen(username: _usernameController.text.trim()),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['error'] ??
                AppTranslations.get('connection_error', lang)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppTranslations.get('cannot_connect', lang)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        final lang = languageProvider.currentLanguage;

        return Scaffold(
          backgroundColor: const Color(0xFF1a1a2e),
          body: Container(
            width: double.infinity,
            height: double.infinity,
            color: const Color(0xFF1a1a2e),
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
                                        color:
                                            Color(0xFFFFD700).withOpacity(0.3),
                                        blurRadius: 50,
                                        spreadRadius: 10)
                                  ],
                                ),
                                child: Center(
                                  child: Image.asset('assets/images/logo.png',
                                      width: 180,
                                      height: 180,
                                      fit: BoxFit.contain),
                                ),
                              ),
                            ),
                            SizedBox(height: 30),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 10, sigmaY: 10),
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
                                        shaderCallback: (bounds) =>
                                            LinearGradient(colors: [
                                          Color(0xFFFFD700),
                                          Color(0xFF00CED1)
                                        ]).createShader(bounds),
                                        child: Text(
                                            AppTranslations.get(
                                                'chess_game', lang),
                                            style: TextStyle(
                                                fontSize: 36,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                                letterSpacing: 2)),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                          AppTranslations.get(
                                              'created_by', lang),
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
                                filter:
                                    ImageFilter.blur(sigmaX: 15, sigmaY: 15),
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
                                        color:
                                            Color(0xFFFFD700).withOpacity(0.3),
                                        width: 2),
                                    boxShadow: [
                                      BoxShadow(
                                          color: Colors.black.withOpacity(0.2),
                                          blurRadius: 20,
                                          offset: Offset(0, 10))
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(AppTranslations.get('welcome', lang),
                                          style: TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white),
                                          textAlign: TextAlign.center),
                                      SizedBox(height: 8),
                                      Text(
                                          AppTranslations.get(
                                              'enter_credentials', lang),
                                          style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.white70),
                                          textAlign: TextAlign.center),
                                      SizedBox(height: 30),

                                      // ── Champ Username ──
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                              color: Color(0xFF00CED1)
                                                  .withOpacity(0.3),
                                              width: 1),
                                        ),
                                        child: TextField(
                                          controller: _usernameController,
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 16),
                                          decoration: InputDecoration(
                                            hintText: AppTranslations.get(
                                                'your_name', lang),
                                            hintStyle: TextStyle(
                                                color: Colors.white54),
                                            prefixIcon: Icon(Icons.person,
                                                color: Color(0xFF00CED1)),
                                            border: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    horizontal: 20,
                                                    vertical: 16),
                                          ),
                                        ),
                                      ),

                                      SizedBox(height: 16),

                                      // ── Champ Password ──
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                              color: Color(0xFF00CED1)
                                                  .withOpacity(0.3),
                                              width: 1),
                                        ),
                                        child: TextField(
                                          controller: _passwordController,
                                          obscureText: _obscurePassword,
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 16),
                                          decoration: InputDecoration(
                                            hintText: AppTranslations.get(
                                                'password', lang),
                                            hintStyle: TextStyle(
                                                color: Colors.white54),
                                            prefixIcon: Icon(Icons.lock,
                                                color: Color(0xFF00CED1)),
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                _obscurePassword
                                                    ? Icons.visibility_off
                                                    : Icons.visibility,
                                                color: Color(0xFF00CED1),
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  _obscurePassword =
                                                      !_obscurePassword;
                                                });
                                              },
                                            ),
                                            border: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    horizontal: 20,
                                                    vertical: 16),
                                          ),
                                          onSubmitted: (_) => _login(),
                                        ),
                                      ),

                                      SizedBox(height: 24),

                                      // ── Bouton Login ──
                                      Container(
                                        height: 56,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(colors: [
                                            Color(0xFFFFD700),
                                            Color(0xFF00CED1)
                                          ]),
                                          borderRadius:
                                              BorderRadius.circular(16),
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
                                            onTap: _isLoading ? null : _login,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            child: Center(
                                              child: _isLoading
                                                  ? SizedBox(
                                                      height: 20,
                                                      width: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        valueColor:
                                                            AlwaysStoppedAnimation<
                                                                    Color>(
                                                                Color(
                                                                    0xFF1a1a2e)),
                                                      ),
                                                    )
                                                  : Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Text(
                                                            AppTranslations.get(
                                                                'login', lang),
                                                            style: TextStyle(
                                                                color: Color(
                                                                    0xFF1a1a2e),
                                                                fontSize: 18,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold)),
                                                        SizedBox(width: 8),
                                                        Icon(
                                                            Icons
                                                                .arrow_forward_rounded,
                                                            color: Color(
                                                                0xFF1a1a2e)),
                                                      ],
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),

                                      SizedBox(height: 16),

                                      // ── Lien Register ──
                                      TextButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    RegisterScreen()),
                                          );
                                        },
                                        child: RichText(
                                          text: TextSpan(
                                            text: AppTranslations.get(
                                                'no_account', lang),
                                            style: TextStyle(
                                                color: Colors.white70),
                                            children: [
                                              TextSpan(
                                                text: AppTranslations.get(
                                                    'signup_link', lang),
                                                style: TextStyle(
                                                  color: Color(0xFFFFD700),
                                                  fontWeight: FontWeight.bold,
                                                  decoration:
                                                      TextDecoration.underline,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 30),
                            Text(AppTranslations.get('copyright', lang),
                                style: TextStyle(
                                    color: Colors.white54, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // ========== BOUTON "À PROPOS" ==========
                Positioned(
                  top: 40,
                  left: 16,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _showAboutDialog,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withOpacity(0.2),
                                  Colors.white.withOpacity(0.1)
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: Color(0xFFFFD700).withOpacity(0.4),
                                  width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                    color: Color(0xFFFFD700).withOpacity(0.3),
                                    blurRadius: 10,
                                    spreadRadius: 1),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.info_outline_rounded,
                                    color: Color(0xFFFFD700), size: 16),
                                SizedBox(width: 4),
                                Text(AppTranslations.get('about', lang),
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // ========== SÉLECTEUR DE LANGUE UNIQUE ==========
                Positioned(
                  top: 40,
                  right: 16,
                  child: LanguageSelector(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────
// PAGE "À PROPOS"
// ─────────────────────────────────────────────────────────────
class _AboutPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        final lang = languageProvider.currentLanguage;

        return Scaffold(
          backgroundColor: Color(0xFF1a1a2e),
          appBar: AppBar(
            title: Text(AppTranslations.get('about_chess_game', lang)),
            backgroundColor: Color(0xFF16213e),
            leading: IconButton(
              icon: Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: Container(
            width: double.infinity,
            height: double.infinity,
            color: const Color(0xFF1a1a2e),
            child: ListView(
              padding: EdgeInsets.all(20),
              children: [
                _buildSection(
                  AppTranslations.get('about_project_title', lang),
                  AppTranslations.get('about_project_content', lang),
                ),
                _buildSection(
                  AppTranslations.get('educational_adventure_title', lang),
                  AppTranslations.get('educational_adventure_content', lang),
                ),
                _buildSection(
                  AppTranslations.get('courses3d_title', lang),
                  AppTranslations.get('courses3d_content', lang),
                ),
                Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: Center(
                    child: ElevatedButton.icon(
                      onPressed: () => launchUrl(
                          Uri.parse('https://chess-classroom-ml3m.onrender.com/'),
                          mode: LaunchMode.externalApplication),
                      icon: Icon(Icons.school),
                      label: Text(AppTranslations.get('open_3d_courses', lang)),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF00CED1),
                          foregroundColor: Colors.black),
                    ),
                  ),
                ),
                _buildSection(
                  AppTranslations.get('community_title', lang),
                  AppTranslations.get('community_content', lang),
                ),
                _buildSection(
                  AppTranslations.get('vision_title', lang),
                  AppTranslations.get('vision_content', lang),
                ),
                _buildSection(
                  AppTranslations.get('new_variant_title', lang),
                  AppTranslations.get('new_variant_content', lang),
                ),
                _buildSection(
                  AppTranslations.get('metaverse_title', lang),
                  AppTranslations.get('metaverse_content', lang),
                ),
                SizedBox(height: 20),
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFFFFD700).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: Color(0xFFFFD700).withOpacity(0.3)),
                  ),
                  child: Text(
                    AppTranslations.get('closing_message', lang),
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
      },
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
