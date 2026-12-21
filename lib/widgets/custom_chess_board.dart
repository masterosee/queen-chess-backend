import 'board_theme.dart';
import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as chess_lib;

class CustomChessBoard extends StatefulWidget {
  final chess_lib.Chess game;
  final Function(String, String)? onMove;
  final bool disabled;
  final double size;
  final bool flipped;

  const CustomChessBoard({
    super.key,
    required this.game,
    this.onMove,
    this.disabled = false,
    this.size = 400.0,
    this.flipped = false,
  });

  @override
  State<CustomChessBoard> createState() => _CustomChessBoardState();
}

class _CustomChessBoardState extends State<CustomChessBoard> {
  // Taille d'une pièce par rapport à sa case (1.0 = toute la case).
  // Lichess ≈ 0.9. Monte vers 1.0 pour agrandir, descends vers 0.8 pour réduire.
  static const double _pieceScale = 0.9;

  bool get _haiti => boardTheme.value == 'haiti';

  @override
  void initState() {
    super.initState();
    boardTheme.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    boardTheme.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  String? _selectedSquare;
  List<String> _possibleMoves = [];
  Map<String, String> _lastMove = {'from': '', 'to': ''};
  // --- Dernier coup (joueur, IA ou adversaire en ligne) ---
  Set<String> _lastFromSet = {};
  Set<String> _lastToSet = {};
  Map<String, String> _prevBoard = {};

  /// Compare le plateau avec l'affichage precedent : les cases qui ont change
  /// donnent le dernier coup, quelle que soit la facon dont la partie a ete mise a jour.
  void _syncLastMove() {
    try {
      final Map<String, String> now = {};
      for (var f = 0; f < 8; f++) {
        for (var r = 1; r <= 8; r++) {
          final sq = '${String.fromCharCode(97 + f)}$r';
          final chess_lib.Piece? p = widget.game.get(sq);
          if (p != null) {
            now[sq] = (p.color == chess_lib.Color.WHITE ? 'w' : 'b') + p.type.toString();
          }
        }
      }
      if (_prevBoard.isEmpty) {
        // Premier affichage (ex. passage de la 3D a la 2D) : on relit l'historique.
        try {
          final dynamic h = (widget.game as dynamic).getHistory({'verbose': true});
          if (h is List && h.isNotEmpty) {
            final dynamic last = h.last;
            _lastFromSet = {last['from'].toString()};
            _lastToSet = {last['to'].toString()};
          }
        } catch (_) {}
      } else {
        final changed = <String>[];
        for (final sq in {..._prevBoard.keys, ...now.keys}) {
          if (_prevBoard[sq] != now[sq]) changed.add(sq);
        }
        if (changed.length >= 2 && changed.length <= 4) {
          _lastFromSet = changed.where((s) => now[s] == null).toSet();
          _lastToSet = changed.where((s) => now[s] != null).toSet();
          _lastMove = {'from': '', 'to': ''};
        } else if (changed.length > 4) {
          _lastFromSet = {};
          _lastToSet = {};
          _lastMove = {'from': '', 'to': ''};
        }
      }
      _prevBoard = now;
    } catch (e) {
      print('Dernier coup illisible: $e');
    }
  }

  void _handleSquareTap(String square) {
    if (widget.disabled) return;

    final piece = widget.game.get(square);
    final isWhiteTurn = widget.game.turn == chess_lib.Color.WHITE;

    if (_selectedSquare == null) {
      // Sélectionner une pièce
      if (piece != null) {
        final isWhitePiece = piece.color == chess_lib.Color.WHITE;

        // Vérifier si c'est le tour de cette pièce
        if ((isWhiteTurn && isWhitePiece) || (!isWhiteTurn && !isWhitePiece)) {
          setState(() {
            _selectedSquare = square;
            _updatePossibleMoves(square);
          });
        }
      }
    } else {
      // Déplacer vers une case
      if (_possibleMoves.contains(square)) {
        try {
          widget.onMove?.call(_selectedSquare!, square);
          _lastMove = {'from': _selectedSquare!, 'to': square};
        } catch (e) {
          print('❌ Erreur de mouvement: $e');
        }
      }
      setState(() {
        _selectedSquare = null;
        _possibleMoves.clear();
      });
    }
  }

  void _updatePossibleMoves(String square) {
    try {
      final movesResult =
          widget.game.moves({'square': square, 'verbose': true});

      List<Map<String, dynamic>> moves;

      if (movesResult is List) {
        moves = movesResult.cast<Map<String, dynamic>>();
      } else if (movesResult is Iterable) {
        moves = movesResult.map<Map<String, dynamic>>((m) {
          return m as Map<String, dynamic>;
        }).toList();
      } else {
        moves = [];
      }

      setState(() {
        _possibleMoves = moves
            .map((m) => m['to'] as String? ?? '')
            .where((to) => to.isNotEmpty)
            .toList();
      });
    } catch (e) {
      print('⚠️ Erreur dans _updatePossibleMoves: $e');
      setState(() => _possibleMoves = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncLastMove();
    const labelSize = 20.0;
    final boardSize = widget.size - (labelSize * 2);

    // Fonction pour inverser les indices visuels
    int getDisplayIndex(int index) {
      return widget.flipped ? 63 - index : index;
    }

    // Fonction pour inverser les colonnes visuelles
    int getDisplayCol(int col) {
      return widget.flipped ? 7 - col : col;
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Column(
        children: [
          // LETTRES EN HAUT
          Row(
            children: [
              SizedBox(width: labelSize),
              ...List.generate(8, (col) {
                final displayCol = getDisplayCol(col);
                return SizedBox(
                  width: boardSize / 8,
                  height: labelSize,
                  child: Center(
                    child: Text(
                      String.fromCharCode(65 + displayCol),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              }),
              SizedBox(width: labelSize),
            ],
          ),

          // RANGÉE PRINCIPALE
          Row(
            children: [
              // CHIFFRES À GAUCHE
              SizedBox(
                width: labelSize,
                height: boardSize,
                child: Column(
                  children: List.generate(8, (row) {
                    final displayRow = widget.flipped ? row + 1 : 8 - row;
                    return SizedBox(
                      width: labelSize,
                      height: boardSize / 8,
                      child: Center(
                        child: Text(
                          '$displayRow',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              // PLATEAU D'ÉCHECS
              Container(
                width: boardSize,
                height: boardSize,
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 8,
                    ),
                    itemCount: 64,
                    itemBuilder: (context, index) {
                      final displayIndex = getDisplayIndex(index);
                      final row = 7 - (displayIndex ~/ 8);
                      final col = displayIndex % 8;

                      // Les coordonnées restent en notation standard
                      final square =
                          '${String.fromCharCode(97 + col)}${row + 1}';
                      final piece = widget.game.get(square);
                      final isLastMoveFrom = _lastMove['from'] == square || _lastFromSet.contains(square);
                      final isLastMoveTo = _lastMove['to'] == square || _lastToSet.contains(square);

                      return _buildSquare(
                        row,
                        col,
                        square,
                        piece,
                        isLastMoveFrom,
                        isLastMoveTo,
                      );
                    },
                  ),
                ),
              ),

              // CHIFFRES À DROITE
              SizedBox(
                width: labelSize,
                height: boardSize,
                child: Column(
                  children: List.generate(8, (row) {
                    final displayRow = widget.flipped ? row + 1 : 8 - row;
                    return SizedBox(
                      width: labelSize,
                      height: boardSize / 8,
                      child: Center(
                        child: Text(
                          '$displayRow',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),

          // LETTRES EN BAS
          Row(
            children: [
              SizedBox(width: labelSize),
              ...List.generate(8, (col) {
                final displayCol = getDisplayCol(col);
                return SizedBox(
                  width: boardSize / 8,
                  height: labelSize,
                  child: Center(
                    child: Text(
                      String.fromCharCode(65 + displayCol),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              }),
              SizedBox(width: labelSize),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSquare(
    int row,
    int col,
    String square,
    chess_lib.Piece? piece,
    bool isLastMoveFrom,
    bool isLastMoveTo,
  ) {
    final isLight = (row + col) % 2 == 0;
    Color backgroundColor;

    if (_selectedSquare == square) {
      backgroundColor = _haiti ? const Color(0xFFFFD60A).withOpacity(0.85) : Colors.blue.withOpacity(0.6);
    } else if (isLastMoveFrom || isLastMoveTo) {
      backgroundColor = _haiti ? const Color(0xFF8FC3E8).withOpacity(0.85) : Colors.amber.withOpacity(0.4);
    } else if (_possibleMoves.contains(square)) {
      backgroundColor = _haiti ? const Color(0xFF27AE60).withOpacity(0.85) : Colors.green.withOpacity(0.5);
    } else {
      backgroundColor =
          _haiti ? (isLight ? const Color(0xFF0B2A9C) : const Color(0xFFD21034)) : (isLight ? const Color(0xFFF0D9B5) : const Color(0xFFB58863));
    }

    return GestureDetector(
      onTap: () => _handleSquareTap(square),
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(
            color: Colors.black.withOpacity(0.1),
            width: 0.5,
          ),
        ),
        child: Stack(
          children: [
            // PIÈCE
            if (piece != null) Center(child: _buildPieceWidget(piece)),

            // INDICATEUR DE PRISE
            if (_possibleMoves.contains(square) &&
                widget.game.get(square) != null)
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.8),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Pièces : symboles pleins pour les deux couleurs, taille proportionnelle à la case.
  // Blanches = remplissage blanc + contour noir. Noires = noir pur.
  Widget _buildPieceImage(chess_lib.Piece piece) {
    final squareSize = (widget.size - 40.0) / 8;
    final letters = {
      chess_lib.PieceType.PAWN: 'P',
      chess_lib.PieceType.KNIGHT: 'N',
      chess_lib.PieceType.BISHOP: 'B',
      chess_lib.PieceType.ROOK: 'R',
      chess_lib.PieceType.QUEEN: 'Q',
      chess_lib.PieceType.KING: 'K',
    };
    final color = piece.color == chess_lib.Color.WHITE ? 'w' : 'b';
    return Center(
      child: Image.asset(
        'assets/pieces/$color${letters[piece.type]}.png',
        width: squareSize,
        height: squareSize,
        fit: BoxFit.contain,
      ),
    );
  }
  Widget _buildPieceWidget(chess_lib.Piece piece) {
    return _buildPieceImage(piece);
    final squareSize = (widget.size - 40.0) / 8; // 40 = 2 x labelSize
    final fontSize = squareSize * _pieceScale;
    final isWhite = piece.color == chess_lib.Color.WHITE;
    final glyph = _getPieceSymbol(piece);

    const fallback = [
      'Noto Sans Symbols 2',
      'Segoe UI Symbol',
      'DejaVu Sans',
      'Arial Unicode MS',
    ];

    final fill = Text(
      glyph,
      style: TextStyle(
        fontSize: fontSize,
        height: 1.0,
        color: isWhite ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
        fontFamilyFallback: fallback,
      ),
    );

    // Les pièces noires n'ont pas besoin de contour.
    if (!isWhite) return Center(child: fill);

    final outline = Text(
      glyph,
      style: TextStyle(
        fontSize: fontSize,
        height: 1.0,
        fontFamilyFallback: fallback,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = fontSize * 0.07
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF000000),
      ),
    );

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [outline, fill],
      ),
    );
  }

  // Symboles PLEINS pour les deux couleurs (la couleur vient du style, pas du symbole).
  // \uFE0E force l'affichage en texte noir/blanc et empêche le pion noir de s'afficher
  // comme un emoji gris.
  String _getPieceSymbol(chess_lib.Piece piece) {
    switch (piece.type) {
      case chess_lib.PieceType.PAWN:
        return '♟\uFE0E';
      case chess_lib.PieceType.KNIGHT:
        return '♞\uFE0E';
      case chess_lib.PieceType.BISHOP:
        return '♝\uFE0E';
      case chess_lib.PieceType.ROOK:
        return '♜\uFE0E';
      case chess_lib.PieceType.QUEEN:
        return '♛\uFE0E';
      case chess_lib.PieceType.KING:
        return '♚\uFE0E';
      default:
        return '';
    }
  }
}
