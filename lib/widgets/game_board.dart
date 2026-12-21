import 'board_theme.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:chess/chess.dart' as chess_lib;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'board3d_stub.dart' if (dart.library.html) 'board3d_web.dart';
import 'custom_chess_board.dart';

/// Echiquier du jeu : 3D (noir et blanc) sur le web, avec un bouton 2D / 3D.
/// Memes parametres que CustomChessBoard : on peut donc remplacer l'un par l'autre.
class GameBoard extends StatefulWidget {
  final chess_lib.Chess game;
  final Function(String, String)? onMove;
  final bool disabled;
  final double size;
  final bool flipped;

  /// Choix 2D / 3D, conserve pendant toute la session.
  static bool use3D = true;

  /// Reglage manuel du centrage (en pixels) : positif = vers la droite,
  /// negatif = vers la gauche. 0 = pile au milieu de la fenetre.
  static double manualShiftX = 0;
  static void setTheme(String key) => setBoardTheme(key);
  static String get theme => boardTheme.value;

  const GameBoard({
    super.key,
    required this.game,
    this.onMove,
    this.disabled = false,
    this.size = 400.0,
    this.flipped = false,
  });

  @override
  State<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends State<GameBoard> {
  final GlobalKey _outerKey = GlobalKey();
  double _shift = 0;
  String _measuredFor = '';
  int _measureCount = 0;

  bool _isGameOver() {
    try {
      return (widget.game as dynamic).game_over == true;
    } catch (_) {
      return false;
    }
  }

  String _stateJson() {
    final dynamic res = widget.game.moves({'verbose': true});
    final legal = <String>[];
    if (res is Iterable) {
      for (final m in res) {
        if (m is Map) legal.add('${m['from']}${m['to']}');
      }
    }
    return jsonEncode({
      'type': 'state',
      'fen': widget.game.fen,
      'turn': widget.game.turn == chess_lib.Color.WHITE ? 'w' : 'b',
      'legal': legal,
      'disabled': widget.disabled,
      'flipped': widget.flipped,
    });
  }

  /// Mesure la position du plateau pour le centrer au milieu de la fenetre
  /// (la pyramide du fond est centree sur la fenetre, pas sur la zone de jeu).
  void _measure() {
    if (!mounted) return;
    final ctx = _outerKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final screenW = MediaQuery.of(context).size.width;
    final key = '${widget.size.round()}|${screenW.round()}';
    if (key != _measuredFor) {
      _measuredFor = key;
      _measureCount = 0;
    }
    if (_measureCount >= 3) return;
    _measureCount++;
    final centerX = box.localToGlobal(Offset(box.size.width / 2, 0)).dx;
    final target = screenW / 2 + GameBoard.manualShiftX;
    final s = (centerX - target).clamp(-300.0, 300.0);
    if ((s - _shift).abs() > 2) setState(() => _shift = s);
  }

  @override
  Widget build(BuildContext context) {
    final show3d = kIsWeb && GameBoard.use3D;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());

    Widget buildBoard(double boardW) => SizedBox(
      width: boardW,
      height: widget.size,
      child: Stack(
        children: [
          Positioned.fill(
            child: show3d
                ? Board3DView(
                    stateJson: _stateJson(),
                    onMove: (from, to) => widget.onMove?.call(from, to),
                    size: widget.size,
                    width: boardW,
                    blocked: _isGameOver(),
                    onToggle: () => setState(() => GameBoard.use3D = false),
                  )
                : CustomChessBoard(
                    game: widget.game,
                    onMove: widget.onMove,
                    disabled: widget.disabled,
                    size: widget.size,
                    flipped: widget.flipped,
                  ),
          ),
          if (kIsWeb && !show3d)
            Positioned(
              top: 4,
              right: 4,
              child: Material(
                color: Colors.black54,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => setState(() => GameBoard.use3D = true),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      '3D',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    // On elargit la zone et on colle le plateau d'un cote : le parent centre la zone,
    // donc le plateau se decale vers le milieu de la fenetre.
    return LayoutBuilder(builder: (context, c) {
      final maxW = c.maxWidth.isFinite ? c.maxWidth : widget.size * 1.5;
      // 3D : zone large (comme la classe 3D) pour un plateau plus grand
      final boardW = show3d
          ? math.max(widget.size, math.min(widget.size * 1.45, maxW))
          : widget.size;
      final room = math.max(0.0, maxW - boardW);
      final extra = math.min(_shift.abs() * 2, room);
      return SizedBox(
        key: _outerKey,
        width: boardW + extra,
        height: widget.size,
        child: Align(
          alignment: _shift >= 0 ? Alignment.centerLeft : Alignment.centerRight,
          child: buildBoard(boardW),
        ),
      );
    });
  }
}
