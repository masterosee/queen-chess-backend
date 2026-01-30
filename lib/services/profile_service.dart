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

  // 🔑 CLÉ API IMGBB (Obtenez la vôtre sur https://api.imgbb.com/)
  // ⚠️ REMPLACEZ 'YOUR_IMGBB_API_KEY' par votre vraie clé
  static const String imgbbApiKey = '2d9165ba29dc83c92adbf1dc80439787';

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
    print('✅ [SERVICE] Username sauvegardé: $username');
  }

  Future<String?> getCurrentUsername() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('current_username');
    print('📱 [SERVICE] Username local: $username');
    return username;
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('current_username');
    print('🗑️ [SERVICE] Cache vidé');
  }

  // 🆕 Sauvegarder le type d'abonnement
  Future<void> saveSubscription(String subscription) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_subscription', subscription);
    print('💾 Abonnement sauvegardé: $subscription');
  }

  // 🆕 Récupérer le type d'abonnement
  Future<String?> getSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    final subscription = prefs.getString('user_subscription');
    print('📖 Abonnement chargé: $subscription');
    return subscription;
  }

  Future<Map<String, dynamic>?> getUserProfile({
    required String username,
  }) async {
    try {
      print('📡 [SERVICE] Chargement profil: $username');
      final url = Uri.parse('$baseUrl/profiles/$username/');
      print('🌐 [SERVICE] URL: $url');

      final response = await http.get(url).timeout(timeout, onTimeout: () {
        throw TimeoutException('Timeout lors du chargement du profil');
      });

      print('📊 [SERVICE] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ [SERVICE] Profil chargé: ${data['username']}');
        print('📸 [SERVICE] Avatar: ${data['avatar_url']}');
        return data;
      } else if (response.statusCode == 404) {
        print('⚠️ [SERVICE] Profil non trouvé: $username');
        return null;
      } else {
        print('❌ [SERVICE] Erreur: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ [SERVICE] Exception getUserProfile: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> createProfile({
    required String username,
    String? bio,
    String? avatarColor,
  }) async {
    try {
      print('🆕 [SERVICE] Création profil: $username');
      final url = Uri.parse('$baseUrl/profiles/create/');
      final body = {
        'username': username,
        'bio': bio ?? 'Nouveau joueur d\'échecs',
        'avatar_color': avatarColor ?? avatarColors[0],
      };

      print('📤 [SERVICE] Body: $body');

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode(body),
          )
          .timeout(timeout);

      print('📊 [SERVICE] Status: ${response.statusCode}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ [SERVICE] Profil créé: ${data['profile']['username']}');
        return data['profile'];
      } else {
        print(
            '❌ [SERVICE] Erreur création: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ [SERVICE] Exception createProfile: $e');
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
      print('📝 [SERVICE] UPDATE PROFILE');
      print('=' * 60);
      print('👤 Username actuel: $username');
      print('🆕 Nouveau username: $newUsername');
      print('📄 Bio: $bio');
      print('🎨 Couleur: $avatarColor');

      final url = Uri.parse('$baseUrl/profiles/$username/update/');
      print('🌐 [SERVICE] URL: $url');

      final body = <String, dynamic>{};

      if (newUsername != null &&
          newUsername.isNotEmpty &&
          newUsername != username) {
        body['username'] = newUsername;
      }
      if (bio != null) body['bio'] = bio;
      if (avatarColor != null) body['avatar_color'] = avatarColor;

      print('📦 [SERVICE] Body: $body');

      if (body.isEmpty) {
        print('⚠️ [SERVICE] Aucun changement');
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

      print('📊 [SERVICE] Status: ${response.statusCode}');
      print('📄 [SERVICE] Response: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ [SERVICE] Profil mis à jour !');
        if (newUsername != null && newUsername != username) {
          await saveCurrentUsername(newUsername);
        }
        print('=' * 60 + '\n');
        return true;
      } else {
        print('❌ [SERVICE] Erreur: ${response.statusCode} - ${response.body}');
        print('=' * 60 + '\n');
        return false;
      }
    } catch (e) {
      print('❌ [SERVICE] Exception updateProfile: $e');
      print('=' * 60 + '\n');
      return false;
    }
  }

  Future<bool> uploadAvatar(String username, dynamic imageFile) async {
    try {
      print('📸 [SERVICE] Upload avatar pour: $username');

      String? imgbbUrl;

      if (kIsWeb) {
        if (imageFile is List<int>) {
          imgbbUrl = await _uploadToImgBB(imageFile, 'avatar.jpg');
        } else {
          print('❌ [SERVICE] Format invalide pour le web');
          return false;
        }
      } else {
        if (imageFile is! File) {
          print('❌ [SERVICE] Format invalide pour mobile');
          return false;
        }
        final bytes = await imageFile.readAsBytes();
        imgbbUrl = await _uploadToImgBB(bytes, 'avatar.jpg');
      }

      if (imgbbUrl == null) {
        print('❌ [SERVICE] Échec upload ImgBB');
        return false;
      }

      print('✅ [SERVICE] Image sur ImgBB: $imgbbUrl');
      return await _updateAvatarUrl(username, imgbbUrl);
    } catch (e) {
      print('❌ [SERVICE] Exception uploadAvatar: $e');
      return false;
    }
  }

  Future<String?> _uploadToImgBB(List<int> imageBytes, String filename) async {
    try {
      print('📤 [SERVICE] Upload vers ImgBB...');

      final url = Uri.parse('https://api.imgbb.com/1/upload');
      final request = http.MultipartRequest('POST', url);

      request.fields['key'] = imgbbApiKey;
      request.fields['image'] = base64Encode(imageBytes);

      final streamedResponse = await request.send().timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw TimeoutException('Timeout ImgBB'),
          );

      final response = await http.Response.fromStream(streamedResponse);
      print('📊 [SERVICE] ImgBB Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final imageUrl = data['data']['url'];
        print('✅ [SERVICE] ImgBB URL: $imageUrl');
        return imageUrl;
      } else {
        print('❌ [SERVICE] ImgBB Error: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ [SERVICE] Exception _uploadToImgBB: $e');
      return null;
    }
  }

  Future<bool> _updateAvatarUrl(String username, String avatarUrl) async {
    try {
      print('🔄 [SERVICE] Mise à jour avatar dans Django...');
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

      print('📊 [SERVICE] Django Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('✅ [SERVICE] Avatar mis à jour dans Django');
        return true;
      } else {
        print('❌ [SERVICE] Erreur Django: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ [SERVICE] Exception _updateAvatarUrl: $e');
      return false;
    }
  }

  Future<bool> deleteAvatar(String username) async {
    try {
      print('🗑️ [SERVICE] Suppression avatar: $username');

      final url = Uri.parse('$baseUrl/profiles/$username/update/');
      final response = await http
          .put(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'avatar_url': null}),
          )
          .timeout(timeout);

      print('📊 [SERVICE] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('✅ [SERVICE] Avatar supprimé');
        return true;
      } else {
        print('❌ [SERVICE] Erreur: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ [SERVICE] Exception deleteAvatar: $e');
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

  // 🆕 NOUVELLES MÉTHODES POUR PREMIUM
  Future<Map<String, dynamic>> getOrCreateProfile(String username) async {
    try {
      print('📡 [SERVICE] getOrCreateProfile: $username');
      final url = Uri.parse('$baseUrl/profiles/profile/');

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'username': username}),
          )
          .timeout(timeout);

      print('📊 [SERVICE] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ [SERVICE] Profil récupéré: ${data['profile']['username']}');
        print('💎 [SERVICE] Premium: ${data['is_premium']}');

        // Sauvegarder le statut d'abonnement localement
        await saveSubscription(data['profile']['subscription']);

        return data;
      } else {
        print('❌ [SERVICE] Erreur: ${response.statusCode} - ${response.body}');
        throw Exception('Failed to get profile: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ [SERVICE] Exception getOrCreateProfile: $e');
      throw Exception('Error getting profile: $e');
    }
  }

  Future<bool> isPremium(String username) async {
    try {
      final data = await getOrCreateProfile(username);
      return data['is_premium'] ?? false;
    } catch (e) {
      print('❌ [SERVICE] Error checking premium status: $e');
      return false;
    }
  }
}
