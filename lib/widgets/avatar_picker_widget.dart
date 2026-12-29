import '../widgets/verre.dart';
import '../config/textes.dart';
import 'package:flutter/material.dart';
import '../config/api_config.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../config/api_config.dart';
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';
import 'dart:io';
import '../config/api_config.dart';
import '../services/profile_service.dart';
import '../config/api_config.dart';

class AvatarPickerWidget extends StatefulWidget {
  final String username;
  final String? currentAvatarUrl;
  final Function(String?)? onAvatarChanged;

  const AvatarPickerWidget({
    Key? key,
    required this.username,
    this.currentAvatarUrl,
    this.onAvatarChanged,
  }) : super(key: key);

  @override
  State<AvatarPickerWidget> createState() => _AvatarPickerWidgetState();
}

class _AvatarPickerWidgetState extends State<AvatarPickerWidget> {
  final ProfileService _profileService = ProfileService();
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  // ═══════════════════════════════════════════════════════════════════
  // UPLOAD AVATAR (✅ Compatible Web + Mobile)
  // ═══════════════════════════════════════════════════════════════════

  Future<void> _pickAndUploadAvatar() async {
    try {
      // Sélectionner une image
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() {
        _isUploading = true;
      });

      bool success;

      if (kIsWeb) {
        // ✅ SUR LE WEB : Utiliser les bytes
        print('🌐 Upload sur Web');
        final bytes = await image.readAsBytes();
        success = await _profileService.uploadAvatar(
          widget.username,
          bytes,
        );
      } else {
        // ✅ SUR MOBILE : Utiliser le fichier
        print('📱 Upload sur Mobile');
        final imageFile = File(image.path);
        success = await _profileService.uploadAvatar(
          widget.username,
          imageFile,
        );
      }

      if (!mounted) return;

      setState(() {
        _isUploading = false;
      });

      if (success) {
        _showSuccess(tx('Avatar mis à jour avec succès'));
        widget.onAvatarChanged?.call(null);
      } else {
        _showError('Erreur lors de l\'upload de l\'avatar');
      }
    } catch (e) {
      print('❌ Erreur upload avatar: $e');
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
        _showError('Erreur: ${e.toString()}');
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // SUPPRIMER AVATAR
  // ═══════════════════════════════════════════════════════════════════

  Future<void> _deleteAvatar() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Verre(child: AlertDialog(
        backgroundColor: couleurVerre,
        surfaceTintColor: Colors.transparent,
        shape: formeVerre,
        title: const Text('Supprimer l\'avatar'),
        content: Text(
          tx('Êtes-vous sûr de vouloir supprimer votre avatar ?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tx('Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      )),
    );

    if (confirmed != true) return;

    setState(() {
      _isUploading = true;
    });

    try {
      final success = await _profileService.deleteAvatar(widget.username);

      if (!mounted) return;

      setState(() {
        _isUploading = false;
      });

      if (success) {
        _showSuccess(tx('Avatar supprimé'));
        widget.onAvatarChanged?.call(null);
      } else {
        _showError('Erreur lors de la suppression');
      }
    } catch (e) {
      print('❌ Erreur delete avatar: $e');
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
        _showError('Erreur: ${e.toString()}');
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // UI HELPERS
  // ═══════════════════════════════════════════════════════════════════

  void _showSuccess(String message) {
    if (!mounted) return;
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
    if (!mounted) return;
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

  // ═══════════════════════════════════════════════════════════════════
  // OBTENIR L'URL COMPLÈTE DE L'AVATAR
  // ═══════════════════════════════════════════════════════════════════

  String? _getFullAvatarUrl() {
    if (widget.currentAvatarUrl == null || widget.currentAvatarUrl!.isEmpty) {
      return null;
    }

    final url = widget.currentAvatarUrl!;

    // Si l'URL commence par http, c'est déjà une URL complète
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    // Sinon, construire l'URL complète
    return ApiConfig.getAvatarUrl(url);
  }

  // ═══════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final avatarUrl = _getFullAvatarUrl();
    final firstLetter =
        widget.username.isNotEmpty ? widget.username[0].toUpperCase() : 'U';

    return Column(
      children: [
        Stack(
          children: [
            // Avatar principal
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.deepPurple,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipOval(
                child: _isUploading
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : avatarUrl != null
                        ? Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              print('❌ Erreur chargement image: $error');
                              return _buildDefaultAvatar(firstLetter);
                            },
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes !=
                                          null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              );
                            },
                          )
                        : _buildDefaultAvatar(firstLetter),
              ),
            ),

            // Bouton modifier (en bas à droite)
            Positioned(
              bottom: 0,
              right: 0,
              child: Material(
                color: Colors.deepPurple,
                shape: const CircleBorder(),
                elevation: 4,
                child: InkWell(
                  onTap: _isUploading ? null : _pickAndUploadAvatar,
                  customBorder: const CircleBorder(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),

            // Bouton supprimer (si un avatar existe)
            if (avatarUrl != null && !_isUploading)
              Positioned(
                top: 0,
                right: 0,
                child: Material(
                  color: Colors.red,
                  shape: const CircleBorder(),
                  elevation: 4,
                  child: InkWell(
                    onTap: _deleteAvatar,
                    customBorder: const CircleBorder(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      child: const Icon(
                        Icons.delete,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 16),

        // Nom d'utilisateur
        Text(
          widget.username,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 8),

        // Bouton changer photo
        if (!_isUploading)
          TextButton.icon(
            onPressed: _pickAndUploadAvatar,
            icon: const Icon(Icons.photo_library),
            label: Text(
              avatarUrl != null ? 'Changer la photo' : 'Ajouter une photo',
            ),
          ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // WIDGET AVATAR PAR DÉFAUT
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildDefaultAvatar(String letter) {
    return Container(
      color: Colors.deepPurple.shade100,
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: Colors.deepPurple.shade700,
          ),
        ),
      ),
    );
  }
}
