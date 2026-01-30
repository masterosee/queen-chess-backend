import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

/// 🆕 Service de gestion Premium/Gratuit
class PremiumService {
  static const bool _isProduction = false;

  static String get _baseUrl {
    if (_isProduction) {
      return 'https://queen-chess-backend.onrender.com';
    } else {
      return 'https://queen-chess-backend.onrender.com';
    }
  }

  /// Vérifier le statut d'abonnement d'un utilisateur
  /// 🔥 CORRECTION: Utilise get-or-create au lieu de get
  static Future<SubscriptionStatus> checkSubscriptionStatus(
      String username) async {
    try {
      print('🔐 Vérification statut premium pour: $username');

      // ✅ CORRIGÉ: Utilise get-or-create pour NE JAMAIS recréer le profil
      final url = Uri.parse('$_baseUrl/api/game/profiles/get-or-create/');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'username': username}),
          )
          .timeout(
            const Duration(seconds: 10),
          );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final subscriptionType = data['subscription_type'] ?? 'FREE';
        final isActive = data['subscription_active'] ?? false;
        final canMultiplayer = data['can_multiplayer'] ?? false;
        final canLessons = data['can_lessons'] ?? false;

        print('✅ Statut récupéré: $subscriptionType (Actif: $isActive)');

        return SubscriptionStatus(
          type: subscriptionType,
          isActive: isActive,
          canAccessMultiplayer: canMultiplayer,
          canAccessLessons: canLessons,
          expiresAt: data['subscription_expires'],
        );
      } else if (response.statusCode == 404) {
        print('⚠️ Profil non trouvé - Création automatique en FREE');
        return SubscriptionStatus(
          type: 'FREE',
          isActive: true,
          canAccessMultiplayer: false,
          canAccessLessons: false,
        );
      } else {
        print('❌ Erreur HTTP ${response.statusCode}');
        return SubscriptionStatus(
          type: 'FREE',
          isActive: true,
          canAccessMultiplayer: false,
          canAccessLessons: false,
        );
      }
    } catch (e) {
      print('❌ Erreur vérification statut: $e');
      return SubscriptionStatus(
        type: 'FREE',
        isActive: true,
        canAccessMultiplayer: false,
        canAccessLessons: false,
      );
    }
  }

  /// Vérifier si un utilisateur peut accéder à un niveau IA
  static Future<bool> canAccessAILevel(String username, int level) async {
    final status = await checkSubscriptionStatus(username);

    // FREE: Seulement niveaux 1-2
    if (status.type == 'FREE') {
      return level <= 2;
    }

    // PREMIUM/STUDENT: Tous les niveaux
    return true;
  }

  /// Vérifier si un utilisateur peut accéder au multijoueur
  static Future<bool> canAccessMultiplayer(String username) async {
    final status = await checkSubscriptionStatus(username);
    return status.canAccessMultiplayer;
  }

  /// Envoyer une demande d'accès premium
  static Future<RequestAccessResult> requestPremiumAccess({
    required String username,
    required String fullName,
    required String email,
    required String phone,
    required String reason,
    String accessType = 'PREMIUM',
  }) async {
    try {
      print('📧 Envoi demande d\'accès premium...');
      print('   Username: $username');
      print('   Nom complet: $fullName');
      print('   Email: $email');
      print('   Téléphone: $phone');
      print('   Type: $accessType');

      final url = Uri.parse('$_baseUrl/api/game/premium/request-access/');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'username': username,
              'full_name': fullName,
              'email': email,
              'phone': phone,
              'reason': reason,
              'access_type': accessType,
            }),
          )
          .timeout(
            const Duration(seconds: 15),
          );

      print('📊 Réponse HTTP: ${response.statusCode}');
      print('📊 Content-Type: ${response.headers['content-type']}');
      print('📊 Body: ${response.body}');

      final contentType = response.headers['content-type'] ?? '';
      if (!contentType.contains('application/json')) {
        print('❌ ERREUR: La réponse n\'est pas du JSON');
        print('❌ Content-Type reçu: $contentType');
        print(
            '❌ Body reçu: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');

        return RequestAccessResult(
          success: false,
          message:
              'Erreur serveur: La route n\'existe pas ou retourne du HTML. '
              'Vérifiez que la route /api/premium/request-access/ est bien configurée dans urls.py',
        );
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final data = jsonDecode(response.body);
          print('✅ Demande envoyée avec succès');
          print('✅ Request ID: ${data['request_id']}');

          return RequestAccessResult(
            success: true,
            message: data['message'] ?? 'Demande envoyée avec succès',
            requestId: data['request_id'],
          );
        } catch (e) {
          print('❌ Erreur décodage JSON: $e');
          return RequestAccessResult(
            success: false,
            message: 'Erreur: Réponse invalide du serveur',
          );
        }
      } else if (response.statusCode == 400) {
        try {
          final data = jsonDecode(response.body);
          print('⚠️ Validation échouée: ${data['error']}');

          return RequestAccessResult(
            success: false,
            message: data['error'] ?? 'Erreur de validation',
          );
        } catch (e) {
          return RequestAccessResult(
            success: false,
            message: 'Erreur de validation des données',
          );
        }
      } else {
        try {
          final data = jsonDecode(response.body);
          print('❌ Erreur serveur: ${data['error']}');

          return RequestAccessResult(
            success: false,
            message: data['error'] ?? 'Erreur serveur',
          );
        } catch (e) {
          return RequestAccessResult(
            success: false,
            message: 'Erreur serveur (${response.statusCode})',
          );
        }
      }
    } catch (e) {
      print('❌ Exception lors de l\'envoi: $e');

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Failed host lookup')) {
        return RequestAccessResult(
          success: false,
          message:
              'Erreur réseau: Impossible de contacter le serveur. Vérifiez votre connexion.',
        );
      } else if (e.toString().contains('TimeoutException')) {
        return RequestAccessResult(
          success: false,
          message: 'Le serveur ne répond pas. Veuillez réessayer.',
        );
      } else if (e.toString().contains('FormatException')) {
        return RequestAccessResult(
          success: false,
          message:
              'Erreur: Le serveur a retourné une réponse invalide (probablement HTML au lieu de JSON). '
              'La route /api/premium/request-access/ n\'existe peut-être pas.',
        );
      } else {
        return RequestAccessResult(
          success: false,
          message: 'Erreur inattendue: ${e.toString()}',
        );
      }
    }
  }

  /// Obtenir le nom du type d'abonnement
  static String getSubscriptionName(String type) {
    switch (type) {
      case 'FREE':
        return 'Gratuit';
      case 'STUDENT':
        return 'Étudiant - Cours';
      case 'PREMIUM':
        return 'Premium';
      default:
        return 'Inconnu';
    }
  }

  /// Obtenir la description d'un niveau IA
  static String getLevelAccessInfo(int level) {
    if (level <= 2) {
      return '🆓 Gratuit';
    } else {
      return '💎 Premium';
    }
  }
}

/// Classe pour le statut d'abonnement
class SubscriptionStatus {
  final String type;
  final bool isActive;
  final bool canAccessMultiplayer;
  final bool canAccessLessons;
  final String? expiresAt;

  SubscriptionStatus({
    required this.type,
    required this.isActive,
    required this.canAccessMultiplayer,
    required this.canAccessLessons,
    this.expiresAt,
  });

  bool get isFree => type == 'FREE';
  bool get isPremium => type == 'PREMIUM';
  bool get isStudent => type == 'STUDENT';

  String get displayName => PremiumService.getSubscriptionName(type);
}

/// Résultat d'une demande d'accès
class RequestAccessResult {
  final bool success;
  final String message;
  final int? requestId;

  RequestAccessResult({
    required this.success,
    required this.message,
    this.requestId,
  });
}
