import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http_parser/http_parser.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;

class ProfileService {
  static const String baseUrl = 'http://127.0.0.1:8000/api/game';
  static const Duration timeout = Duration(seconds: 10);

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
        // ✅ NE PAS créer automatiquement, retourner null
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

  Future<bool> uploadAvatar(String username, dynamic imageFile) async {
    try {
      if (kIsWeb) {
        if (imageFile is List<int>) {
          return await uploadAvatarWeb(username, imageFile, 'avatar.jpg');
        } else {
          print('❌ Format d\'image invalide pour le web');
          return false;
        }
      }

      if (imageFile is! File) {
        print('❌ Format d\'image invalide pour mobile');
        return false;
      }

      print('📤 Upload avatar pour: $username (MOBILE)');
      final url = Uri.parse('$baseUrl/profiles/$username/avatar/');
      print('🌐 URL: $url');

      final request = http.MultipartRequest('POST', url);
      final file = await http.MultipartFile.fromPath(
        'avatar',
        imageFile.path,
        contentType: MediaType('image', 'jpeg'),
      );

      request.files.add(file);
      print('🚀 Envoi de la requête...');

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Timeout lors de l\'upload');
        },
      );

      final response = await http.Response.fromStream(streamedResponse);
      print('📊 Status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('✅ Avatar uploadé avec succès');
        return true;
      } else {
        print('❌ Erreur upload: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Erreur uploadAvatar: $e');
      return false;
    }
  }

  Future<bool> uploadAvatarWeb(
      String username, List<int> imageBytes, String filename) async {
    try {
      print('📤 Upload avatar pour: $username (WEB)');
      final url = Uri.parse('$baseUrl/profiles/$username/avatar/');

      final request = http.MultipartRequest('POST', url);
      final file = http.MultipartFile.fromBytes(
        'avatar',
        imageBytes,
        filename: filename,
        contentType: MediaType('image', 'jpeg'),
      );

      request.files.add(file);
      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        print('✅ Avatar uploadé avec succès');
        return true;
      } else {
        print('❌ Erreur upload: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Erreur uploadAvatarWeb: $e');
      return false;
    }
  }

  Future<bool> deleteAvatar(String username) async {
    try {
      print('🗑️ Suppression avatar pour: $username');
      final url = Uri.parse('$baseUrl/profiles/$username/avatar/delete/');

      final response = await http.delete(url).timeout(timeout);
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
