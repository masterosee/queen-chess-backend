import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/language_provider.dart';

/// Petit menu de langues pour la barre du haut.
class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key});

  static const List<String> codes = ['fr', 'en', 'es', 'it', 'pt'];

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<LanguageProvider>(context);
    return PopupMenuButton<String>(
      tooltip: provider.getLanguageName(),
      color: const Color(0xF21A1A2E),
      offset: const Offset(0, 44),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0x59FFD700)),
      ),
      onSelected: provider.setLanguage,
      itemBuilder: (context) => [
        for (final lang in LanguageProvider.availableLanguages)
          if (codes.contains(lang['code']))
            PopupMenuItem<String>(
              value: lang['code'],
              child: Text(
                '${lang['flag']}  ${_court(lang['code']!)}',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: lang['code'] == provider.currentLanguage
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(provider.getLanguageFlag(), style: const TextStyle(fontSize: 20)),
            const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }
}

/// Nom court d'une langue : Fr, Eng, Es, It, Pt...
String _court(String code) =>
    code == 'en' ? 'Eng' : code[0].toUpperCase() + code.substring(1);
