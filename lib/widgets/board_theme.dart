import 'dart:ui' show Color;
import 'package:flutter/foundation.dart';
import 'board3d_stub.dart' if (dart.library.html) 'board3d_web.dart';

/// Theme du plateau partage entre la 2D et la 3D : 'default' ou 'haiti'.
final ValueNotifier<String> boardTheme = ValueNotifier<String>(getBoard3DTheme());

void setBoardTheme(String key) {
  setBoard3DTheme(key);
  boardTheme.value = key;
}

/// Couleurs des cases du plateau 2D : [claire, foncee].
const Map<String, List<Color>> couleursPlateau = {
  'default': [Color(0xFFF0D9B5), Color(0xFFB58863)],
  'bw': [Color(0xFFE8E8E8), Color(0xFF6F6F6F)],
  'universel': [Color(0xFFF0D9B5), Color(0xFFB58863)],
  'classic': [Color(0xFFCFB07A), Color(0xFF6B3F1D)],
  'orange': [Color(0xFFFFEAA6), Color(0xFFC4560F)],
  'indigo': [Color(0xFFA797F2), Color(0xFF4535A6)],
  'haiti': [Color(0xFF0B2A9C), Color(0xFFD21034)],
};

Color couleurCase(String theme, bool claire) =>
    (couleursPlateau[theme] ?? couleursPlateau['default']!)[claire ? 0 : 1];
