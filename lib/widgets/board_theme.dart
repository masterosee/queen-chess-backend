import 'package:flutter/foundation.dart';
import 'board3d_stub.dart' if (dart.library.html) 'board3d_web.dart';

/// Theme du plateau partage entre la 2D et la 3D : 'default' ou 'haiti'.
final ValueNotifier<String> boardTheme = ValueNotifier<String>(getBoard3DTheme());

void setBoardTheme(String key) {
  setBoard3DTheme(key);
  boardTheme.value = key;
}