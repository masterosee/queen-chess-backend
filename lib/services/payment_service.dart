// lib/services/payment_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class PaymentService {
  static const bool _isProduction = false;

  static String get _baseUrl {
    if (_isProduction) {
      return 'https://chessmeta.pythonanywhere.com';
    } else {
      return 'https://chessmeta.pythonanywhere.com';
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // INITIER UN PAIEMENT
  // ══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> initiatePayment({
    required String username,
    required String paymentMethod, // NATCASH, MONCASH, STRIPE
    required String subscriptionType, // STUDENT, PREMIUM
    required double amount,
    String currency = 'HTG',
    int? durationDays,
  }) async {
    try {
      // ✅ CORRECTION: Utiliser la bonne route
      final url = Uri.parse('$_baseUrl/api/game/payments/initiate/');

      print('💰 Tentative de paiement...');
      print('   URL: $url');
      print('   Method: $paymentMethod');
      print('   Type: $subscriptionType');
      print('   Amount: $amount $currency');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'username': username,
              'payment_method': paymentMethod,
              'subscription_type': subscriptionType,
              'amount': amount,
              'currency': currency,
              'duration_days': durationDays ?? 30,
            }),
          )
          .timeout(
            const Duration(seconds: 15),
          );

      print('💰 Initiate payment response: ${response.statusCode}');
      print('📊 Response body: ${response.body}');

      // ✅ VÉRIFIER SI LA RÉPONSE EST DU JSON
      final contentType = response.headers['content-type'] ?? '';
      if (!contentType.contains('application/json')) {
        print('❌ ERREUR: La réponse n\'est pas du JSON');
        print('❌ Content-Type reçu: $contentType');
        print(
            '❌ Body (500 premiers caractères): ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');

        return {
          'success': false,
          'error': 'La route de paiement n\'existe pas sur le serveur. '
              'Veuillez contacter le support ou utiliser la demande d\'accès premium.',
        };
      }

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'payment_id': data['payment_id'],
          'payment_url': data['payment_url'],
        };
      } else if (response.statusCode == 400) {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['error'] ?? 'Données invalides',
        };
      } else if (response.statusCode == 404) {
        return {
          'success': false,
          'error':
              'La fonctionnalité de paiement n\'est pas encore disponible. '
                  'Veuillez utiliser la demande d\'accès premium à la place.',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['error'] ?? 'Erreur lors de l\'initiation du paiement',
        };
      }
    } on FormatException catch (e) {
      print('❌ FormatException: $e');
      return {
        'success': false,
        'error': 'Le serveur a retourné une réponse invalide. '
            'La route de paiement n\'existe peut-être pas encore.',
      };
    } catch (e) {
      print('❌ Initiate payment error: $e');

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Failed host lookup')) {
        return {
          'success': false,
          'error': 'Erreur réseau: Impossible de contacter le serveur.',
        };
      } else if (e.toString().contains('TimeoutException')) {
        return {
          'success': false,
          'error': 'Le serveur ne répond pas. Veuillez réessayer.',
        };
      } else {
        return {
          'success': false,
          'error': 'Erreur: ${e.toString()}',
        };
      }
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // HISTORIQUE DES PAIEMENTS
  // ══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getPaymentHistory(String username) async {
    try {
      final url =
          Uri.parse('$_baseUrl/api/game/payments/history/?username=$username');

      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(
        const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'payments': data['payments'] ?? [],
        };
      } else if (response.statusCode == 404) {
        return {
          'success': true,
          'payments': [],
        };
      } else {
        return {
          'success': false,
          'error': 'Erreur lors de la récupération de l\'historique',
        };
      }
    } catch (e) {
      print('❌ Get payment history error: $e');
      return {
        'success': false,
        'error': 'Erreur: $e',
      };
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // PRIX PAR TYPE D'ABONNEMENT
  // ══════════════════════════════════════════════════════════════════

  Map<String, dynamic> getPricing() {
    return {
      'STUDENT': {
        'name': 'Étudiant - Cours',
        'monthly': 500.0, // HTG
        'yearly': 5000.0, // HTG
        'features': [
          'Accès aux cours',
          'Niveaux d\'IA 1-5',
          'Mode multijoueur',
          'Support prioritaire',
        ],
      },
      'PREMIUM': {
        'name': 'Premium',
        'monthly': 1000.0, // HTG
        'yearly': 10000.0, // HTG
        'features': [
          'Tous les cours',
          'Tous les niveaux d\'IA',
          'Mode multijoueur illimité',
          'Analyses de parties',
          'Tournois exclusifs',
          'Support VIP',
        ],
      },
    };
  }

  // ══════════════════════════════════════════════════════════════════
  // HELPER: Formater le montant
  // ══════════════════════════════════════════════════════════════════

  String formatAmount(double amount, String currency) {
    if (currency == 'HTG') {
      return '${amount.toStringAsFixed(0)} HTG';
    } else if (currency == 'USD') {
      return '\$${amount.toStringAsFixed(2)}';
    } else {
      return '${amount.toStringAsFixed(2)} $currency';
    }
  }
}
