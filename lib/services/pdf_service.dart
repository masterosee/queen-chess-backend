import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class PDFService {
  // 🔥 IMPORTANT : URL de votre application Firebase
  static const String firebaseAppUrl = 'https://chessmeta-ossinyb.web.app';

  /// Ouvre le Guide des Échecs (PDF)
  static Future<void> openChessGuide() async {
    if (kIsWeb) {
      // Sur le web, ouvre le PDF depuis Firebase Hosting
      final pdfUrl = '$firebaseAppUrl/assets/documents/Guides_des_Echecs.pdf';
      await _openURL(pdfUrl);
    } else {
      // Sur mobile/desktop, ouvre le PDF local
      // TODO: Implémenter l'ouverture locale si nécessaire
      print('⚠️ Ouverture PDF sur mobile pas encore implémentée');
    }
  }

  /// Ouvre une URL dans un nouvel onglet/navigateur
  static Future<void> _openURL(String url) async {
    final uri = Uri.parse(url);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication, // Ouvre dans un nouvel onglet
        );
        print('✅ PDF ouvert : $url');
      } else {
        print('❌ Impossible d\'ouvrir l\'URL : $url');
      }
    } catch (e) {
      print('❌ Erreur lors de l\'ouverture du PDF : $e');
    }
  }

  /// Ouvre le PDF avec Google Docs Viewer (alternative)
  static Future<void> openChessGuideWithViewer() async {
    final pdfUrl = '$firebaseAppUrl/assets/documents/Guides_des_Echecs.pdf';
    final viewerUrl =
        'https://docs.google.com/viewer?url=$pdfUrl&embedded=true';

    await _openURL(viewerUrl);
  }

  /// Affiche une boîte de dialogue pour choisir comment ouvrir le PDF
  static void showPDFOptionsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.picture_as_pdf, color: Colors.red),
            SizedBox(width: 8),
            Text('Guide des Échecs'),
          ],
        ),
        content: Text('Comment souhaitez-vous accéder au guide ?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openChessGuideWithViewer();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.open_in_browser, size: 18),
                SizedBox(width: 4),
                Text('Visionneuse Google'),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openChessGuide();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.launch, size: 18),
                SizedBox(width: 4),
                Text('Ouvrir directement'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
