// lib/screens/payment_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import '../services/payment_service.dart';
import '../services/auth_service.dart';
import '../config/translations.dart';
import '../config/language_provider.dart';

class PaymentScreen extends StatefulWidget {
  final String username;

  const PaymentScreen({
    Key? key,
    required this.username,
  }) : super(key: key);

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen>
    with TickerProviderStateMixin {
  final _paymentService = PaymentService();
  final _authService = AuthService();

  String _selectedSubscription = 'PREMIUM';
  String _selectedDuration = 'yearly';
  String _selectedPaymentMethod = 'MONCASH';
  bool _isLoading = false;
  bool _isCheckingStatus = false;

  late AnimationController _headerController;
  late Animation<double> _headerAnimation;

  @override
  void initState() {
    super.initState();
    _headerController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
    _headerAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _headerController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _headerController.dispose();
    super.dispose();
  }

  /// Retourne les données de pricing avec les noms et features traduits
  Map<String, dynamic> _getPricing(String lang) {
    final t = (String key) => AppTranslations.get(key, lang);
    return {
      'STUDENT': {
        'name': t('student_plan_name'),
        'monthly': 500.0,
        'yearly': 5000.0,
        'features': [
          t('student_feature_courses'),
          t('student_feature_ai'),
          t('student_feature_multiplayer'),
          t('student_feature_support'),
        ],
      },
      'PREMIUM': {
        'name': t('premium_plan_name'),
        'monthly': 1000.0,
        'yearly': 10000.0,
        'features': [
          t('premium_feature_all_courses'),
          t('premium_feature_all_ai'),
          t('premium_feature_unlimited_multiplayer'),
          t('premium_feature_analysis'),
          t('premium_feature_tournaments'),
          t('premium_feature_vip'),
          t('premium_feature_badge'),
        ],
      },
    };
  }

  double _currentPrice(Map<String, dynamic> pricing) {
    return pricing[_selectedSubscription][_selectedDuration];
  }

  int get _durationDays => _selectedDuration == 'monthly' ? 30 : 365;

  Future<void> _checkPaymentStatus(String lang) async {
    final t = (String key) => AppTranslations.get(key, lang);
    setState(() => _isCheckingStatus = true);
    try {
      final userInfo = await _authService.getUserInfo();
      if (userInfo != null && mounted) {
        final subscriptionType = userInfo['subscription_type'];
        if (subscriptionType == 'PREMIUM' || subscriptionType == 'STUDENT') {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t('premium_now_active')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ));
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) Navigator.of(context).pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t('payment_verifying')),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('connection_error_retry')),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ));
      }
    } finally {
      if (mounted) setState(() => _isCheckingStatus = false);
    }
  }

  Future<void> _initiatePayment(
      Map<String, dynamic> pricing, String lang) async {
    final t = (String key) => AppTranslations.get(key, lang);
    setState(() => _isLoading = true);
    try {
      final result = await _paymentService.initiatePayment(
        username: widget.username,
        paymentMethod: _selectedPaymentMethod,
        subscriptionType: _selectedSubscription,
        amount: _currentPrice(pricing),
        currency: 'HTG',
        durationDays: _durationDays,
      );
      if (!mounted) return;
      if (result['success']) {
        final paymentId = result['payment_id'];
        _showPaymentInstructions(
            context,
            {
              'payment_method': _selectedPaymentMethod,
              'amount': _currentPrice(pricing),
              'currency': 'HTG',
              'transaction_id': paymentId.toString(),
              'instructions':
                  _getPaymentInstructions(_selectedPaymentMethod, lang),
            },
            lang);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['error'] ?? t('error')),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${AppTranslations.get('error', lang)}: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, dynamic> _getPaymentInstructions(String method, String lang) {
    final t = (String key) => AppTranslations.get(key, lang);
    switch (method) {
      case 'MONCASH':
        return {
          'message': t('moncash_instructions'),
          'phone': '+509 3737-3737',
          'ussd_code': '*202#',
        };
      case 'NATCASH':
        return {
          'message': t('natcash_instructions'),
          'phone': '+509 4848-4848',
          'ussd_code': '*505#',
        };
      case 'STRIPE':
        return {'message': t('stripe_instructions')};
      default:
        return {'message': ''};
    }
  }

  void _showPaymentInstructions(
      BuildContext context, Map<String, dynamic> data, String lang) {
    final t = (String key) => AppTranslations.get(key, lang);
    final instructions = data['instructions'];
    final method = data['payment_method'];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 500),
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
                      color: const Color(0xFFFFD700).withOpacity(0.3),
                      width: 2),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 30,
                        offset: const Offset(0, 15))
                  ],
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [
                                Color(0xFFFFD700),
                                Color(0xFF00CED1)
                              ]),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                    color: const Color(0xFFFFD700)
                                        .withOpacity(0.4),
                                    blurRadius: 10,
                                    spreadRadius: 2)
                              ],
                            ),
                            child: Icon(
                              method == 'MONCASH'
                                  ? Icons.phone_android
                                  : method == 'NATCASH'
                                      ? Icons.account_balance_wallet
                                      : Icons.credit_card,
                              color: const Color(0xFF1a1a2e),
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              t('payment_instructions_title'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Message instructions
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFF00CED1).withOpacity(0.3)),
                        ),
                        child: Text(
                          instructions['message'],
                          style: const TextStyle(
                              fontSize: 15, color: Colors.white, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Détails
                      _buildPaymentDetailCard(
                        icon: method == 'MONCASH' || method == 'NATCASH'
                            ? Icons.phone_android
                            : Icons.credit_card,
                        label: t('method_label'),
                        value: method,
                        color: const Color(0xFFFFD700),
                        t: t,
                      ),
                      const SizedBox(height: 12),
                      if (instructions['phone'] != null) ...[
                        _buildPaymentDetailCard(
                          icon: Icons.phone,
                          label: t('phone_to_contact'),
                          value: instructions['phone'],
                          color: const Color(0xFF00CED1),
                          copyable: true,
                          t: t,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (instructions['ussd_code'] != null) ...[
                        _buildPaymentDetailCard(
                          icon: Icons.dialpad,
                          label: t('ussd_code_label'),
                          value: instructions['ussd_code'],
                          color: const Color(0xFF9c88ff),
                          copyable: true,
                          t: t,
                        ),
                        const SizedBox(height: 12),
                      ],
                      _buildPaymentDetailCard(
                        icon: Icons.attach_money,
                        label: t('amount_label'),
                        value: '${data['amount']} ${data['currency']}',
                        color: const Color(0xFF32cd32),
                        t: t,
                      ),
                      const SizedBox(height: 12),
                      _buildPaymentDetailCard(
                        icon: Icons.numbers,
                        label: t('reference_label'),
                        value: data['transaction_id'],
                        color: const Color(0xFFFFD700),
                        copyable: true,
                        t: t,
                      ),
                      const SizedBox(height: 20),

                      // Avertissement
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: Colors.orange.withOpacity(0.4)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline,
                                color: Colors.orange, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t('important_label'),
                                    style: const TextStyle(
                                      color: Colors.orange,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    method == 'STRIPE'
                                        ? t('stripe_simulation_warning')
                                        : t('payment_after_notice'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.orange[200],
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Sécurité
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00CED1).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: const Color(0xFF00CED1).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_user,
                                color: Color(0xFF00CED1), size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                t('secure_payment_verified'),
                                style: const TextStyle(
                                    fontSize: 11, color: Color(0xFF00CED1)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Boutons
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 50,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [
                                  Color(0xFF00CED1),
                                  Color(0xFF00CED1),
                                ]),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                      color: const Color(0xFF00CED1)
                                          .withOpacity(0.3),
                                      blurRadius: 10,
                                      spreadRadius: 1)
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _isCheckingStatus
                                      ? null
                                      : () async {
                                          await _checkPaymentStatus(lang);
                                        },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Center(
                                    child: _isCheckingStatus
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2),
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.refresh,
                                                  color: Colors.white,
                                                  size: 20),
                                              const SizedBox(width: 8),
                                              Text(
                                                t('verify_status'),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: const Color(0xFFFFD700)
                                        .withOpacity(0.3)),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => Navigator.of(context).pop(),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Center(
                                    child: Text(
                                      t('close'),
                                      style: const TextStyle(
                                        color: Color(0xFFFFD700),
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildPaymentDetailCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required Function(String) t,
    bool copyable = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(value,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              icon: Icon(Icons.copy, color: color, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('$label ${t('copied_suffix')}'),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 2),
                ));
              },
              tooltip: t('copy_tooltip'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context).currentLanguage;
    final t = (String key) => AppTranslations.get(key, lang);
    final pricing = _getPricing(lang);

    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF1a1a2e),
        child: Stack(
          children: [
            // Arrière-plan
            Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/background.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            // Gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF1a1a2e).withOpacity(0.9),
                    const Color(0xFF16213e).withOpacity(0.95),
                  ],
                ),
              ),
            ),
            // Contenu
            Positioned.fill(
              child: SafeArea(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Bouton retour
                      Align(
                        alignment: Alignment.topLeft,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  Colors.white.withOpacity(0.2),
                                  Colors.white.withOpacity(0.1),
                                ]),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: const Color(0xFF00CED1)
                                        .withOpacity(0.3),
                                    width: 1.5),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back,
                                    color: Colors.white),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Header animé
                      ScaleTransition(
                        scale: _headerAnimation,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  const Color(0xFFFFD700).withOpacity(0.2),
                                  const Color(0xFF00CED1).withOpacity(0.2),
                                ]),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: const Color(0xFFFFD700)
                                        .withOpacity(0.3),
                                    width: 2),
                                boxShadow: [
                                  BoxShadow(
                                      color: const Color(0xFFFFD700)
                                          .withOpacity(0.3),
                                      blurRadius: 20,
                                      spreadRadius: 2)
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [
                                        Color(0xFFFFD700),
                                        Color(0xFF00CED1)
                                      ]),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                            color: const Color(0xFFFFD700)
                                                .withOpacity(0.4),
                                            blurRadius: 15,
                                            spreadRadius: 2)
                                      ],
                                    ),
                                    child: const Icon(Icons.diamond,
                                        color: Color(0xFF1a1a2e), size: 40),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ShaderMask(
                                          shaderCallback: (bounds) =>
                                              const LinearGradient(colors: [
                                            Color(0xFFFFD700),
                                            Color(0xFF00CED1)
                                          ]).createShader(bounds),
                                          child: Text(
                                            t('unlock_all_title'),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          t('access_all_features'),
                                          style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Section Abonnement
                      _buildGlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('choose_subscription'),
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 16),
                            _buildSubscriptionCard('STUDENT', pricing),
                            const SizedBox(height: 12),
                            _buildSubscriptionCard('PREMIUM', pricing),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section Durée
                      _buildGlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('duration_label'),
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                    child: _buildDurationButton(
                                        'monthly', t('monthly_label'))),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: _buildDurationButton(
                                        'yearly', t('yearly_label'))),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section Méthode de paiement
                      _buildGlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('payment_method_section'),
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 12),
                            _buildPaymentMethodTile(
                              'MONCASH',
                              'Moncash (Digicel)',
                              Icons.phone_android,
                              subtitle: t('mobile_money_haiti'),
                            ),
                            _buildPaymentMethodTile(
                              'NATCASH',
                              'Natcash (Natcom)',
                              Icons.account_balance_wallet,
                              subtitle: t('mobile_money_haiti'),
                            ),
                            _buildPaymentMethodTile(
                              'STRIPE',
                              'Carte bancaire (Stripe)',
                              Icons.credit_card,
                              subtitle: t('stripe_coming_soon'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Résumé
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [
                                const Color(0xFFFFD700).withOpacity(0.15),
                                const Color(0xFF00CED1).withOpacity(0.15),
                              ]),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color:
                                      const Color(0xFFFFD700).withOpacity(0.4),
                                  width: 2),
                              boxShadow: [
                                BoxShadow(
                                    color: const Color(0xFFFFD700)
                                        .withOpacity(0.2),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10))
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.receipt_long,
                                        color: Color(0xFFFFD700)),
                                    const SizedBox(width: 8),
                                    Text(
                                      t('summary_label'),
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _buildSummaryRow(
                                  t('subscription_colon'),
                                  pricing[_selectedSubscription]['name'],
                                ),
                                _buildSummaryRow(
                                  t('duration_colon'),
                                  _selectedDuration == 'monthly'
                                      ? t('one_month')
                                      : t('one_year'),
                                ),
                                _buildSummaryRow(
                                    t('method_colon'), _selectedPaymentMethod),
                                Container(
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  height: 1,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      Colors.white.withOpacity(0.0),
                                      Colors.white.withOpacity(0.3),
                                      Colors.white.withOpacity(0.0),
                                    ]),
                                  ),
                                ),
                                _buildSummaryRow(
                                  t('total_label'),
                                  '${_currentPrice(pricing).toStringAsFixed(0)} HTG',
                                  isTotal: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Bouton paiement
                      Container(
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [Color(0xFFFFD700), Color(0xFF00CED1)]),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                                color: const Color(0xFFFFD700).withOpacity(0.4),
                                blurRadius: 15,
                                spreadRadius: 2)
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _isLoading
                                ? null
                                : () => _initiatePayment(pricing, lang),
                            borderRadius: BorderRadius.circular(16),
                            child: Center(
                              child: _isLoading
                                  ? const SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                Color(0xFF1a1a2e)),
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.payment,
                                            size: 24, color: Color(0xFF1a1a2e)),
                                        const SizedBox(width: 12),
                                        Text(
                                          t('continue_payment'),
                                          style: const TextStyle(
                                            color: Color(0xFF1a1a2e),
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Badge sécurité
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00CED1).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFF00CED1).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lock,
                                color: Color(0xFF00CED1), size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                t('secure_payment_auto'),
                                style: const TextStyle(
                                    fontSize: 11, color: Color(0xFF00CED1)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Widget helper pour les cartes avec fond verre
  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.15),
                Colors.white.withOpacity(0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: const Color(0xFFFFD700).withOpacity(0.3), width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10))
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildSubscriptionCard(String type, Map<String, dynamic> pricing) {
    final info = pricing[type];
    final isSelected = _selectedSubscription == type;

    return GestureDetector(
      onTap: () => setState(() => _selectedSubscription = type),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(colors: [
                  const Color(0xFFFFD700).withOpacity(0.25),
                  const Color(0xFF00CED1).withOpacity(0.25),
                ])
              : null,
          color: isSelected ? null : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFFD700)
                : Colors.white.withOpacity(0.2),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: [Color(0xFFFFD700), Color(0xFF00CED1)])
                        : null,
                    color: isSelected ? null : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color:
                        isSelected ? const Color(0xFF1a1a2e) : Colors.white54,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    info['name'],
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...info['features'].map<Widget>((feature) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Color(0xFF00CED1), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          feature,
                          style: const TextStyle(
                              fontSize: 14, color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationButton(String duration, String label) {
    final isSelected = _selectedDuration == duration;
    return Container(
      height: 50,
      decoration: BoxDecoration(
        gradient: isSelected
            ? const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFF00CED1)])
            : null,
        color: isSelected ? null : Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              isSelected ? Colors.transparent : Colors.white.withOpacity(0.2),
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                    color: const Color(0xFFFFD700).withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 1)
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _selectedDuration = duration),
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isSelected ? const Color(0xFF1a1a2e) : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodTile(
    String method,
    String label,
    IconData icon, {
    String? subtitle,
  }) {
    final isSelected = _selectedPaymentMethod == method;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: isSelected
            ? LinearGradient(colors: [
                const Color(0xFFFFD700).withOpacity(0.2),
                const Color(0xFF00CED1).withOpacity(0.2),
              ])
            : null,
        color: isSelected ? null : Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? const Color(0xFFFFD700)
              : Colors.white.withOpacity(0.2),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: RadioListTile<String>(
        value: method,
        groupValue: _selectedPaymentMethod,
        onChanged: (value) => setState(() => _selectedPaymentMethod = value!),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFFFD700).withOpacity(0.2)
                    : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: isSelected ? const Color(0xFFFFD700) : Colors.white70,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                  if (subtitle != null)
                    Text(subtitle,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        activeColor: const Color(0xFFFFD700),
        controlAffinity: ListTileControlAffinity.trailing,
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 18 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: Colors.white70,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 22 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
              color: isTotal ? const Color(0xFFFFD700) : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
