import 'package:flutter/widgets.dart';

/// Version vide pour les plateformes autres que le web (Android, iOS, Windows...).
class Board3DView extends StatelessWidget {
  final String stateJson;
  final void Function(String from, String to) onMove;
  final double size;

  /// Largeur de la zone 3D (par defaut : carree). Une zone large agrandit le plateau.
  final double? width;
  final VoidCallback? onToggle;
  final bool blocked;
  const Board3DView({
    super.key,
    required this.stateJson,
    required this.onMove,
    required this.size,
    this.width,
    this.onToggle,
    this.blocked = false,
  });

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: width ?? size, height: size);
}

void setBoard3DTheme(String key) {}

String getBoard3DTheme() => 'default';
