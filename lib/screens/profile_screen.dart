import '../widgets/verre.dart';
import '../config/textes.dart';
import 'package:flutter/material.dart';
import '../services/profile_service.dart';
import '../widgets/avatar_picker_widget.dart';

class ProfileScreen extends StatefulWidget {
  final String? username;
  final Function(String)? onUsernameUpdated; // <-- AJOUT IMPORTANT !

  const ProfileScreen({
    Key? key,
    this.username,
    this.onUsernameUpdated, // <-- AJOUT IMPORTANT !
  }) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _profileService = ProfileService();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;
  String? _currentUsername;
  String? _selectedColor;
  bool _shouldReloadParent = false; // <-- AJOUT

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      String? username = widget.username;
      if (username == null) {
        username = await _profileService.getCurrentUsername();
      }

      if (username == null) {
        if (mounted) {
          _showUsernameDialog();
        }
        return;
      }

      print('📡 [SCREEN] Chargement profil pour: $username');
      final profile = await _profileService.getUserProfile(username: username);

      if (profile == null) {
        print('⚠️ [SCREEN] Profil non trouvé, création...');
        final newProfile =
            await _profileService.createProfile(username: username);

        if (mounted) {
          setState(() {
            _profile = newProfile;
            _currentUsername = newProfile?['username'];
            _usernameController.text = newProfile?['username'] ?? '';
            _bioController.text = newProfile?['bio'] ?? '';
            _selectedColor = newProfile?['avatar_color'];
            _isLoading = false;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _profile = profile;
          _currentUsername = profile['username'];
          _usernameController.text = profile['username'] ?? '';
          _bioController.text = profile['bio'] ?? '';
          _selectedColor = profile['avatar_color'];
          _isLoading = false;
        });

        print('✅ [SCREEN] Profil chargé:');
        print('   Username: ${profile['username']}');
        print('   Avatar: ${profile['avatar_url']}');
      }
    } catch (e) {
      print('❌ [SCREEN] Erreur chargement profil: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showError('Erreur lors du chargement du profil');
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // ✅ CRITIQUE : MISE À JOUR CORRIGÉE
  // ═══════════════════════════════════════════════════════════════════
  Future<void> _updateProfile() async {
    if (_currentUsername == null) {
      _showError(tx('Erreur: nom d\'utilisateur non défini'));
      return;
    }

    final newUsername = _usernameController.text.trim();
    final newBio = _bioController.text.trim();

    print('\n${'=' * 60}');
    print('📝 [SCREEN] MISE À JOUR DU PROFIL');
    print('=' * 60);
    print('👤 Username actuel: $_currentUsername');
    print('🆕 Nouveau username: $newUsername');
    print('📄 Bio: $newBio');

    if (newUsername.isEmpty) {
      _showError(tx('Le nom d\'utilisateur ne peut pas être vide'));
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // 1. Mettre à jour sur le serveur
      final success = await _profileService.updateProfile(
        username: _currentUsername!,
        newUsername: newUsername,
        bio: newBio,
        avatarColor: _selectedColor,
      );

      if (!mounted) return;

      if (success) {
        print('✅ [SCREEN] Mise à jour réussie sur le serveur');

        // ✅ CRITIQUE : Marquer que le parent doit recharger
        _shouldReloadParent = true;

        // ✅ CRITIQUE : Sauvegarder le NOUVEAU username
        await _profileService.saveCurrentUsername(newUsername);
        print('💾 [SCREEN] Username sauvegardé localement: $newUsername');

        // ✅ CORRECTION : Recharger avec le NOUVEAU username explicitement
        _currentUsername = newUsername;
        final profile =
            await _profileService.getUserProfile(username: newUsername);

        if (profile != null && mounted) {
          setState(() {
            _profile = profile;
            _usernameController.text = profile['username'] ?? '';
            _bioController.text = profile['bio'] ?? '';
            _selectedColor = profile['avatar_color'];
            _isSaving = false;
            _isEditing = false;
          });
        }

        _showSuccess(tx('Profil mis à jour avec succès'));

        // ✅ CRITIQUE : Notifier le parent du changement
        if (widget.onUsernameUpdated != null) {
          widget.onUsernameUpdated!(newUsername);
        }

        await Future.delayed(const Duration(milliseconds: 800));

        // ✅ CRITIQUE : Retourner le nouveau username au parent
        if (mounted) {
          Navigator.of(context).pop(newUsername);
        }
      } else {
        print('❌ [SCREEN] Échec de la mise à jour');
        setState(() {
          _isSaving = false;
        });
        _showError(tx('Erreur lors de la mise à jour du profil'));
      }
    } catch (e) {
      print('❌ [SCREEN] Erreur _updateProfile: $e');
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        _showError('Erreur: $e');
      }
    }

    print('=' * 60 + '\n');
  }

  // ═══════════════════════════════════════════════════════════════════
  // ✅ CRITIQUE : CORRECTION DU willPop
  // ═══════════════════════════════════════════════════════════════════
  Future<bool> _onWillPop() async {
    // Si l'username a changé, le retourner au parent
    final currentSavedUsername = await _profileService.getCurrentUsername();
    if (_shouldReloadParent && currentSavedUsername != null) {
      Navigator.of(context).pop(currentSavedUsername);
      return false;
    }
    return true;
  }

  // ═══════════════════════════════════════════════════════════════════
  // AUTRES MÉTHODES (inchangées)
  // ═══════════════════════════════════════════════════════════════════
  void _showColorPicker() {
    showDialog(
      context: context,
      builder: (context) => Verre(child: AlertDialog(
        backgroundColor: couleurVerre,
        surfaceTintColor: Colors.transparent,
        shape: formeVerre,
        title: const Text('Choisir une couleur d\'avatar'),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: ProfileService.avatarColors.length,
            itemBuilder: (context, index) {
              final color = ProfileService.avatarColors[index];
              final isSelected = color == _selectedColor;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedColor = color;
                  });
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Color(
                      int.parse(color.substring(1), radix: 16) + 0xFF000000,
                    ),
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: Color(0xFF28CC0F), width: 3)
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Color(0x8C232428),
                              blurRadius: 8,
                              spreadRadius: 2,
                            )
                          ]
                        : null,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Color(0xFF28CC0F), size: 24)
                      : null,
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      )),
    );
  }

  Future<void> _showUsernameDialog() async {
    final TextEditingController controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Verre(child: AlertDialog(
        backgroundColor: couleurVerre,
        surfaceTintColor: Colors.transparent,
        shape: formeVerre,
        title: const Text('Bienvenue !'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Veuillez entrer votre nom d\'utilisateur :'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Nom d\'utilisateur',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const Text('Continuer'),
          ),
        ],
      )),
    );

    if (result != null && result.isNotEmpty) {
      await _profileService.saveCurrentUsername(result);
      _loadProfile();
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ✅ CRITIQUE : Ajouter le WillPopScope
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mon Profil'),
          backgroundColor: Colors.deepPurple,
          actions: [
            if (!_isEditing)
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () {
                  setState(() {
                    _isEditing = true;
                  });
                },
                tooltip: 'Modifier le profil',
              ),
            if (_isEditing)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isEditing = false;
                    _usernameController.text = _profile?['username'] ?? '';
                    _bioController.text = _profile?['bio'] ?? '';
                    _selectedColor = _profile?['avatar_color'];
                  });
                },
                tooltip: tx('Annuler'),
              ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _profile == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        const Text('Impossible de charger le profil'),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadProfile,
                          icon: const Icon(Icons.refresh),
                          label: Text(tx('Réessayer')),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        // Avatar
                        AvatarPickerWidget(
                          username: _currentUsername ?? 'Utilisateur',
                          currentAvatarUrl: _profile?['avatar_url'],
                          onAvatarChanged: (newUrl) async {
                            print('📸 [SCREEN] Avatar changé: $newUrl');
                            await _loadProfile();
                          },
                        ),
                        const SizedBox(height: 32),
                        // Informations du profil
                        _buildProfileCard(),
                        const SizedBox(height: 24),
                        // Statistiques
                        _buildStatsCard(),
                        const SizedBox(height: 24),
                        // Actions
                        _buildActionsCard(),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nom d'utilisateur
            TextField(
              controller: _usernameController,
              enabled: _isEditing,
              decoration: InputDecoration(
                labelText: 'Nom d\'utilisateur',
                prefixIcon: const Icon(Icons.person),
                border:
                    _isEditing ? const OutlineInputBorder() : InputBorder.none,
              ),
              style: TextStyle(
                fontSize: 16,
                color: _isEditing ? Colors.black : Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            // Bio
            TextField(
              controller: _bioController,
              enabled: _isEditing,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: 'Bio',
                hintText: 'Parlez-nous de vous...',
                prefixIcon: const Icon(Icons.description),
                border:
                    _isEditing ? const OutlineInputBorder() : InputBorder.none,
              ),
              style: TextStyle(
                fontSize: 14,
                color: _isEditing ? Colors.black : Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            // Couleur d'avatar
            if (_isEditing) ...[
              const Text(
                'Couleur de l\'avatar',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _showColorPicker,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _selectedColor != null
                              ? Color(
                                  int.parse(
                                        _selectedColor!.substring(1),
                                        radix: 16,
                                      ) +
                                      0xFF000000,
                                )
                              : Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text('Changer la couleur'),
                      const Spacer(),
                      const Icon(Icons.arrow_forward_ios, size: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            // Bouton de sauvegarde
            if (_isEditing)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _updateProfile,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(_isSaving ? 'Enregistrement...' : 'Enregistrer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistiques',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildStatRow(
              Icons.videogame_asset,
              tx('Parties jouées'),
              '${_profile?['games_played'] ?? 0}',
            ),
            const Divider(),
            _buildStatRow(
              Icons.emoji_events,
              'Victoires',
              '${_profile?['wins'] ?? 0}',
              color: Colors.green,
            ),
            const Divider(),
            _buildStatRow(
              Icons.close,
              tx('Défaites'),
              '${_profile?['losses'] ?? 0}',
              color: Colors.red,
            ),
            const Divider(),
            _buildStatRow(
              Icons.star,
              'Rating',
              '${_profile?['rating'] ?? 1000}',
              color: Colors.amber,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsCard() {
    return Card(
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.refresh, color: Colors.blue),
            title: const Text('Recharger le profil'),
            onTap: _loadProfile,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Vider le cache'),
            onTap: () async {
              await _profileService.clearCache();
              _showSuccess(tx('Cache vidé'));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(IconData icon, String label, String value,
      {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: color ?? Colors.grey[600], size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
