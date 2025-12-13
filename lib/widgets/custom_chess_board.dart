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
  String? _selectedSquare;
  List<String> _possibleMoves = [];
  Map<String, String> _lastMove = {'from': '', 'to': ''};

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
                      final isLastMoveFrom = _lastMove['from'] == square;
                      final isLastMoveTo = _lastMove['to'] == square;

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
      backgroundColor = Colors.blue.withOpacity(0.6);
    } else if (isLastMoveFrom || isLastMoveTo) {
      backgroundColor = Colors.amber.withOpacity(0.4);
    } else if (_possibleMoves.contains(square)) {
      backgroundColor = Colors.green.withOpacity(0.5);
    } else {
      backgroundColor =
          isLight ? const Color(0xFFF0D9B5) : const Color(0xFFB58863);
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

  // 🔥 CORRECTION : Fonction simplifiée pour afficher les pièces
  Widget _buildPieceWidget(chess_lib.Piece piece) {
    // Version SIMPLE avec symboles Unicode uniquement
    return Center(
      child: Text(
        _getPieceSymbol(piece),
        style: TextStyle(
          fontSize: 32,
          color: piece.color == chess_lib.Color.WHITE
              ? Colors.white
              : Colors.black,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _getPieceSymbol(chess_lib.Piece piece) {
    switch (piece.type) {
      case chess_lib.PieceType.PAWN:
        return piece.color == chess_lib.Color.WHITE ? '♙' : '♟';
      case chess_lib.PieceType.KNIGHT:
        return piece.color == chess_lib.Color.WHITE ? '♘' : '♞';
      case chess_lib.PieceType.BISHOP:
        return piece.color == chess_lib.Color.WHITE ? '♗' : '♝';
      case chess_lib.PieceType.ROOK:
        return piece.color == chess_lib.Color.WHITE ? '♖' : '♜';
      case chess_lib.PieceType.QUEEN:
        return piece.color == chess_lib.Color.WHITE ? '♕' : '♛';
      case chess_lib.PieceType.KING:
        return piece.color == chess_lib.Color.WHITE ? '♔' : '♚';
      default:
        return '';
    }
  }
}
