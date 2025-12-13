class ChessGame {
  final String gameId;
  final String? whitePlayer;
  final String? blackPlayer;
  final String currentFen;
  final String status;
  final List<GameMove> moves;
  final DateTime createdAt;

  ChessGame({
    required this.gameId,
    this.whitePlayer,
    this.blackPlayer,
    required this.currentFen,
    required this.status,
    required this.moves,
    required this.createdAt,
  });

  factory ChessGame.fromJson(Map<String, dynamic> json) {
    return ChessGame(
      gameId: json['game_id'],
      whitePlayer: json['white_player'],
      blackPlayer: json['black_player'],
      currentFen: json['current_fen'],
      status: json['status'],
      moves: (json['moves'] as List)
          .map((move) => GameMove.fromJson(move))
          .toList(),
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class GameMove {
  final int moveNumber;
  final String fromSquare;
  final String toSquare;
  final DateTime moveTime;

  GameMove({
    required this.moveNumber,
    required this.fromSquare,
    required this.toSquare,
    required this.moveTime,
  });

  factory GameMove.fromJson(Map<String, dynamic> json) {
    return GameMove(
      moveNumber: json['move_number'],
      fromSquare: json['from_square'],
      toSquare: json['to_square'],
      moveTime: DateTime.parse(json['move_time']),
    );
  }
}
