import 'dart:convert';
import '../config/api_config.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http_parser/http_parser.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;

class ProfileService {
  static String get baseUrl => ApiConfig.gameApiUrl;
  static const Duration timeout = Duration(seconds: 10);

  // 🔑 VOTRE CLÉ API IMGBB (à récupérer sur https://api.imgbb.com/)
  static const String imgbbApiKey = 'VOTRE_CLE_API_IMGBB_ICI';

  static const List<String> avatarColors = [
    '#FF6B6B',
    '#4ECDC4',
    '#45B7D1',
    '#FFA07A',
    '#98D8C8',
    '#F7DC6F',
    '#BB8FCE',
    '#85C1E2',
    '#F8B88B',
    '#AED6F1',
    '#A9DFBF',
    '#F9E79F',
    '#D7BDE2',
    '#FAD7A0',
    '#A3E4D7',
  ];

  Future<void> saveCurrentUsername(String username) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_username', username);
    print('✅ Username sauvegardé localement: $username');
  }

  Future<String?> getCurrentUsername() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('current_username');
    print('📱 Username local: $username');
    return username;
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('current_username');
    print('🗑️ Cache vidé');
  }

  Future<Map<String, dynamic>?> getUserProfile({
    required String username,
  }) async {
    try {
      print('📡 Chargement profil pour: $username');
      final url = Uri.parse('$baseUrl/profiles/$username/');
      print('🌐 URL: $url');

      final response = await http.get(url).timeout(timeout, onTimeout: () {
        throw TimeoutException('Timeout lors du chargement du profil');
      });

      print('📊 Status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Profil chargé: ${data['username']}');
        print('📸 Avatar URL: ${data['avatar_url']}');
        return data;
      } else if (response.statusCode == 404) {
        print('⚠️ Profil non trouvé pour: $username');
        return null;
      } else {
        print('❌ Erreur: ${response.statusCode}');
        print('Body: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Erreur getUserProfile: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> createProfile({
    required String username,
    String? bio,
    String? avatarColor,
  }) async {
    try {
      print('🆕 Création profil pour: $username');
      final url = Uri.parse('$baseUrl/profiles/create/');
      final body = {
        'username': username,
        'bio': bio ?? 'Nouveau joueur d\'échecs',
        'avatar_color': avatarColor ?? avatarColors[0],
      };

      print('📤 Body: $body');
      print('🌐 URL: $url');

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode(body),
          )
          .timeout(timeout);

      print('📊 Status code: ${response.statusCode}');
      print('📄 Response: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ Profil créé/récupéré: ${data['profile']['username']}');
        return data['profile'];
      } else {
        print('❌ Erreur création: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('❌ Erreur createProfile: $e');
      return null;
    }
  }

  Future<bool> updateProfile({
    required String username,
    String? newUsername,
    String? bio,
    String? avatarColor,
  }) async {
    try {
      print('\n${'=' * 60}');
      print('📝 UPDATE PROFILE');
      print('=' * 60);
      print('👤 Username actuel: $username');
      print('🆕 Nouveau username: $newUsername');
      print('📄 Bio: $bio');
      print('🎨 Couleur: $avatarColor');

      final url = Uri.parse('$baseUrl/profiles/$username/update/');
      print('🌐 URL: $url');

      final body = <String, dynamic>{};

      if (newUsername != null &&
          newUsername.isNotEmpty &&
          newUsername != username) {
        body['username'] = newUsername;
      }

      if (bio != null) {
        body['bio'] = bio;
      }

      if (avatarColor != null) {
        body['avatar_color'] = avatarColor;
      }

      print('📦 Body: $body');

      if (body.isEmpty) {
        print('⚠️ Aucun changement à envoyer');
        print('=' * 60 + '\n');
        return true;
      }

      final response = await http
          .put(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(body),
          )
          .timeout(timeout);

      print('📊 Status: ${response.statusCode}');
      print('📄 Response: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ Profil mis à jour !');

        if (newUsername != null && newUsername != username) {
          await saveCurrentUsername(newUsername);
          print('💾 Username sauvegardé: $newUsername');
        }

        print('=' * 60 + '\n');
        return true;
      } else {
        print('❌ Erreur ${response.statusCode}: ${response.body}');
        print('=' * 60 + '\n');
        return false;
      }
    } catch (e) {
      print('❌ Exception: $e');
      print('=' * 60 + '\n');
      return false;
    }
  }

  // ✨ NOUVELLE FONCTION : Upload vers ImgBB puis mise à jour Django
  Future<bool> uploadAvatar(String username, dynamic imageFile) async {
    try {
      String? imgbbUrl;

      if (kIsWeb) {
        if (imageFile is List<int>) {
          imgbbUrl = await _uploadToImgBB(imageFile, 'avatar.jpg');
        } else {
          print('❌ Format d\'image invalide pour le web');
          return false;
        }
      } else {
        if (imageFile is! File) {
          print('❌ Format d\'image invalide pour mobile');
          return false;
        }
        final bytes = await imageFile.readAsBytes();
        imgbbUrl = await _uploadToImgBB(bytes, 'avatar.jpg');
      }

      if (imgbbUrl == null) {
        print('❌ Échec upload vers ImgBB');
        return false;
      }

      print('✅ Image uploadée sur ImgBB: $imgbbUrl');

      // Maintenant, mettre à jour le profil Django avec l'URL ImgBB
      return await _updateAvatarUrl(username, imgbbUrl);
    } catch (e) {
      print('❌ Erreur uploadAvatar: $e');
      return false;
    }
  }

  // 📤 Upload vers ImgBB
  Future<String?> _uploadToImgBB(List<int> imageBytes, String filename) async {
    try {
      print('📤 Upload vers ImgBB...');

      final url = Uri.parse('https://api.imgbb.com/1/upload');
      final request = http.MultipartRequest('POST', url);

      // Ajouter la clé API
      request.fields['key'] = imgbbApiKey;

      // Ajouter l'image en base64
      final base64Image = base64Encode(imageBytes);
      request.fields['image'] = base64Image;

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Timeout lors de l\'upload ImgBB');
        },
      );

      final response = await http.Response.fromStream(streamedResponse);
      print('📊 ImgBB Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final imageUrl = data['data']['url'];
        print('✅ Image uploadée: $imageUrl');
        return imageUrl;
      } else {
        print('❌ Erreur ImgBB: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Erreur _uploadToImgBB: $e');
      return null;
    }
  }

  // 🔄 Mettre à jour l'URL de l'avatar dans Django
  Future<bool> _updateAvatarUrl(String username, String avatarUrl) async {
    try {
      print('🔄 Mise à jour URL avatar dans Django...');
      final url = Uri.parse('$baseUrl/profiles/$username/update/');

      final response = await http
          .put(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode({'avatar_url': avatarUrl}),
          )
          .timeout(timeout);

      print('📊 Django Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('✅ Avatar URL mis à jour dans Django');
        return true;
      } else {
        print('❌ Erreur mise à jour Django: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Erreur _updateAvatarUrl: $e');
      return false;
    }
  }

  // SUPPRIMÉ uploadAvatarWeb car maintenant géré par uploadAvatar

  Future<bool> deleteAvatar(String username) async {
    try {
      print('🗑️ Suppression avatar pour: $username');

      // Mettre l'avatar_url à null dans Django
      final url = Uri.parse('$baseUrl/profiles/$username/update/');
      final response = await http
          .put(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'avatar_url': null}),
          )
          .timeout(timeout);

      print('📊 Status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('✅ Avatar supprimé');
        return true;
      } else {
        print('❌ Erreur: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Erreur deleteAvatar: $e');
      return false;
    }
  }

  String generateInitials(String username) {
    if (username.isEmpty) return 'U';
    final parts = username.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (username.length >= 2) {
      return username.substring(0, 2).toUpperCase();
    }
    return username[0].toUpperCase();
  }
}
