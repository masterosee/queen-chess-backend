import 'package:flutter/material.dart';
import '../services/premium_service.dart';

/// 🆕 Dialog pour demander l'accès Premium - FORMULAIRE COMPLET
class PremiumRequestDialog extends StatefulWidget {
  final String username;
  final String featureName; // "IA Niveau X" ou "Multijoueur"
  final String accessType; // "PREMIUM" ou "STUDENT"

  const PremiumRequestDialog({
    super.key,
    required this.username,
    required this.featureName,
    this.accessType = 'PREMIUM',
  });

  @override
  State<PremiumRequestDialog> createState() => _PremiumRequestDialogState();
}

class _PremiumRequestDialogState extends State<PremiumRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _reasonController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final result = await PremiumService.requestPremiumAccess(
        username: widget.username,
        fullName: _fullNameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        reason: _reasonController.text.trim(),
        accessType: widget.accessType,
      );

      if (!mounted) return;

      if (result.success) {
        Navigator.pop(context, true);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    result.message,
                    style: TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        setState(() {
          _errorMessage = result.message;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1a1a2e),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Color(0xFFFFD700).withOpacity(0.3), width: 2),
      ),
      title: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(0xFFFFD700).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.diamond,
              color: Color(0xFFFFD700),
              size: 24,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Accès Premium',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bandeau info
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(0xFF00CED1).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Color(0xFF00CED1).withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock,
                      color: Color(0xFF00CED1),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Fonctionnalité réservée : ${widget.featureName}',
                        style: TextStyle(
                          color: Color(0xFF00CED1),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 20),

              Text(
                'Remplissez ce formulaire pour demander l\'accès premium :',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),

              SizedBox(height: 20),

              // Champ Nom complet
              Text(
                'Nom complet *',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              TextFormField(
                controller: _fullNameController,
                decoration: InputDecoration(
                  hintText: 'Votre nom complet',
                  hintStyle: TextStyle(color: Colors.white54),
                  prefixIcon: Icon(Icons.person, color: Color(0xFFFFD700)),
                  filled: true,
                  fillColor: Color(0xFF16213e),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFFFFD700)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFF00CED1), width: 2),
                  ),
                ),
                style: TextStyle(color: Colors.white),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nom complet requis';
                  }
                  if (value.trim().length < 3) {
                    return 'Nom trop court';
                  }
                  return null;
                },
              ),

              SizedBox(height: 20),

              // Champ Email
              Text(
                'Votre email *',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  hintText: 'exemple@email.com',
                  hintStyle: TextStyle(color: Colors.white54),
                  prefixIcon: Icon(Icons.email, color: Color(0xFFFFD700)),
                  filled: true,
                  fillColor: Color(0xFF16213e),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFFFFD700)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFF00CED1), width: 2),
                  ),
                ),
                style: TextStyle(color: Colors.white),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email requis';
                  }
                  if (!value.contains('@') || !value.contains('.')) {
                    return 'Email invalide';
                  }
                  return null;
                },
              ),

              SizedBox(height: 20),

              // Champ Téléphone
              Text(
                'Numéro de téléphone *',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  hintText: '+509 1234 5678',
                  hintStyle: TextStyle(color: Colors.white54),
                  prefixIcon: Icon(Icons.phone, color: Color(0xFFFFD700)),
                  filled: true,
                  fillColor: Color(0xFF16213e),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFFFFD700)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFF00CED1), width: 2),
                  ),
                ),
                style: TextStyle(color: Colors.white),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Téléphone requis';
                  }
                  if (value.trim().length < 8) {
                    return 'Numéro invalide';
                  }
                  return null;
                },
              ),

              SizedBox(height: 20),

              // Champ Raison
              Text(
                'Pourquoi souhaitez-vous l\'accès premium ? *',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              TextFormField(
                controller: _reasonController,
                decoration: InputDecoration(
                  hintText: 'Exemple: Je suis un élève passionné d\'échecs...',
                  hintStyle: TextStyle(color: Colors.white54),
                  prefixIcon: Icon(Icons.message, color: Color(0xFFFFD700)),
                  filled: true,
                  fillColor: Color(0xFF16213e),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFFFFD700)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFF00CED1), width: 2),
                  ),
                ),
                style: TextStyle(color: Colors.white),
                maxLines: 4,
                maxLength: 300,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez expliquer votre motivation';
                  }
                  if (value.trim().length < 20) {
                    return 'Veuillez donner plus de détails (min 20 caractères)';
                  }
                  return null;
                },
              ),

              SizedBox(height: 12),

              // Message erreur
              if (_errorMessage != null)
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),

              SizedBox(height: 12),

              // Info supplémentaire
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Color(0xFFFFD700).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Color(0xFFFFD700),
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Votre demande sera examinée sous 48h. Vous recevrez une réponse par email.',
                        style: TextStyle(
                          color: Color(0xFFFFD700),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
          child: Text(
            'Annuler',
            style: TextStyle(color: Color(0xFF00CED1)),
          ),
        ),
        ElevatedButton.icon(
          onPressed: _isSubmitting ? null : _submitRequest,
          icon: _isSubmitting
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Icon(Icons.send),
          label: Text(_isSubmitting ? 'Envoi...' : 'Envoyer la demande'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFFFFD700),
            foregroundColor: Color(0xFF1a1a2e),
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}

/// Fonction helper pour afficher le dialog facilement
Future<bool> showPremiumRequestDialog(
  BuildContext context, {
  required String username,
  required String featureName,
  String accessType = 'PREMIUM',
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PremiumRequestDialog(
      username: username,
      featureName: featureName,
      accessType: accessType,
    ),
  );

  return result ?? false;
}
