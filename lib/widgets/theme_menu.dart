import 'package:flutter/material.dart';
import 'board_theme.dart';
import 'package:provider/provider.dart';
import '../config/language_provider.dart';

/// Menu deroulant des couleurs du plateau. Le drapeau haitien reste ovale.
class ThemeMenu extends StatelessWidget {
  const ThemeMenu({super.key});

  static const Map<String, String> _noms = {
    'bw': 'Noir et blanc',
    'universel': 'Universel',
    'classic': 'Classique',
    'orange': 'Orange-jaune',
    'indigo': 'Indigo-violet',
    'haiti': 'Haitian flag',
  };

  static const Map<String, Map<String, String>> _traductions = {
    'it': {'universel': 'Universale', 'bw': 'Bianco e nero', 'classic': 'Classico', 'orange': 'Arancione-giallo', 'indigo': 'Indaco-viola'},
    'pt': {'universel': 'Universal', 'bw': 'Preto e branco', 'classic': 'Clássico', 'orange': 'Laranja-amarelo', 'indigo': 'Índigo-roxo'},
    'en': {'universel': 'Universal', 'bw': 'Black and white', 'classic': 'Classic', 'orange': 'Orange-yellow', 'indigo': 'Indigo-purple'},
    'es': {'universel': 'Universal', 'bw': 'Blanco y negro', 'classic': 'Clásico', 'orange': 'Naranja-amarillo', 'indigo': 'Índigo-púrpura'},
  };

  static Widget _pastille(String cle) {
    if (cle == 'haiti') {
      return Container(
        width: 60,
        height: 34,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFF40C4FF), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0xCC1E5BFF), blurRadius: 10, offset: Offset(0, -3)),
            BoxShadow(color: Color(0xCCFF2D55), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.asset('assets/images/haiti_flag.png', fit: BoxFit.cover),
        ),
      );
    }
    final c = couleursPlateau[cle]!;
    return SizedBox(
      width: 60,
      child: Center(
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white70, width: 2),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c[1], c[1], c[0], c[0]],
              stops: const [0, 0.5, 0.5, 1],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: boardTheme,
      builder: (context, actuel, _) {
        final lang = Provider.of<LanguageProvider>(context).currentLanguage;
        String nomDe(String cle) => _traductions[lang]?[cle] ?? _noms[cle]!;
        final String? choisi = _noms.containsKey(actuel) ? actuel : null;
        return PopupMenuButton<String>(
          tooltip: choisi == null ? '' : nomDe(choisi),
          color: const Color(0xD91B1C1F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0x6639FF14), width: 1.5),
          ),
          onSelected: setBoardTheme,
          itemBuilder: (context) => [
            for (final e in _noms.entries)
              PopupMenuItem<String>(
                value: e.key,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _pastille(e.key),
                    const SizedBox(width: 12),
                    Text(nomDe(e.key),
                        style: TextStyle(
                          color: e.key == 'haiti' ? const Color(0xFF40A9FF) : const Color(0xFF28CC0F),
                          shadows: [Shadow(color: e.key == 'haiti' ? const Color(0xFF2979FF) : const Color(0xFF28CC0F), blurRadius: 8)],
                          fontWeight: e.key == choisi ? FontWeight.bold : FontWeight.normal,
                        )),
                  ],
                ),
              ),
          ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (choisi != null) _pastille(choisi) else const Icon(Icons.palette, color: Colors.white, size: 30),
              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
            ],
          ),
        );
      },
    );
  }
}
