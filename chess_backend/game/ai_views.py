"""
Moteur d'IA d'échecs optimisé avec Alpha-Beta pruning
ELO estimé: 1800-2000 (niveau club/intermédiaire avancé)
"""
import chess
import random
from typing import Tuple, Optional, Dict
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
import json

class ChessAI:
    """Moteur d'échecs avec Alpha-Beta pruning et évaluation positionnelle avancée"""
    
    # Tables de valeurs positionnelles (bonus pour placer les pièces aux bonnes cases)
    PAWN_TABLE = [
        0,  0,  0,  0,  0,  0,  0,  0,
        50, 50, 50, 50, 50, 50, 50, 50,
        10, 10, 20, 30, 30, 20, 10, 10,
        5,  5, 10, 25, 25, 10,  5,  5,
        0,  0,  0, 20, 20,  0,  0,  0,
        5, -5,-10,  0,  0,-10, -5,  5,
        5, 10, 10,-20,-20, 10, 10,  5,
        0,  0,  0,  0,  0,  0,  0,  0
    ]
    
    KNIGHT_TABLE = [
        -50,-40,-30,-30,-30,-30,-40,-50,
        -40,-20,  0,  0,  0,  0,-20,-40,
        -30,  0, 10, 15, 15, 10,  0,-30,
        -30,  5, 15, 20, 20, 15,  5,-30,
        -30,  0, 15, 20, 20, 15,  0,-30,
        -30,  5, 10, 15, 15, 10,  5,-30,
        -40,-20,  0,  5,  5,  0,-20,-40,
        -50,-40,-30,-30,-30,-30,-40,-50
    ]
    
    BISHOP_TABLE = [
        -20,-10,-10,-10,-10,-10,-10,-20,
        -10,  0,  0,  0,  0,  0,  0,-10,
        -10,  0,  5, 10, 10,  5,  0,-10,
        -10,  5,  5, 10, 10,  5,  5,-10,
        -10,  0, 10, 10, 10, 10,  0,-10,
        -10, 10, 10, 10, 10, 10, 10,-10,
        -10,  5,  0,  0,  0,  0,  5,-10,
        -20,-10,-10,-10,-10,-10,-10,-20
    ]
    
    ROOK_TABLE = [
        0,  0,  0,  0,  0,  0,  0,  0,
        5, 10, 10, 10, 10, 10, 10,  5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        0,  0,  0,  5,  5,  0,  0,  0
    ]
    
    QUEEN_TABLE = [
        -20,-10,-10, -5, -5,-10,-10,-20,
        -10,  0,  0,  0,  0,  0,  0,-10,
        -10,  0,  5,  5,  5,  5,  0,-10,
        -5,  0,  5,  5,  5,  5,  0, -5,
        0,  0,  5,  5,  5,  5,  0, -5,
        -10,  5,  5,  5,  5,  5,  0,-10,
        -10,  0,  5,  0,  0,  0,  0,-10,
        -20,-10,-10, -5, -5,-10,-10,-20
    ]
    
    KING_MG_TABLE = [  # Middle game
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -20,-30,-30,-40,-40,-30,-30,-20,
        -10,-20,-20,-20,-20,-20,-20,-10,
        20, 20,  0,  0,  0,  0, 20, 20,
        20, 30, 10,  0,  0, 10, 30, 20
    ]
    
    KING_EG_TABLE = [  # Endgame
        -50,-40,-30,-20,-20,-30,-40,-50,
        -30,-20,-10,  0,  0,-10,-20,-30,
        -30,-10, 20, 30, 30, 20,-10,-30,
        -30,-10, 30, 40, 40, 30,-10,-30,
        -30,-10, 30, 40, 40, 30,-10,-30,
        -30,-10, 20, 30, 30, 20,-10,-30,
        -30,-30,  0,  0,  0,  0,-30,-30,
        -50,-30,-30,-30,-30,-30,-30,-50
    ]
    
    # Valeurs des pièces
    PIECE_VALUES = {
        chess.PAWN: 100,
        chess.KNIGHT: 320,
        chess.BISHOP: 330,
        chess.ROOK: 500,
        chess.QUEEN: 900,
        chess.KING: 20000
    }
    
    def __init__(self, skill_level: int = 3):
        """
        skill_level: 1-5
        1 = depth 3, basique
        2 = depth 4, faible
        3 = depth 5, moyen (défaut)
        4 = depth 6, fort
        5 = depth 7, très fort
        """
        self.depth_map = {1: 3, 2: 4, 3: 5, 4: 6, 5: 7}
        self.max_depth = self.depth_map.get(skill_level, 5)
        self.transposition_table: Dict[str, Tuple[int, int, Optional[chess.Move]]] = {}
        self.nodes_searched = 0
    
    def get_position_value(self, piece: chess.Piece, square: int, is_endgame: bool) -> int:
        """Retourne le bonus positionnel pour une pièce sur une case donnée"""
        if piece.color == chess.BLACK:
            square = 63 - square  # Inverser pour les noirs
        
        piece_type = piece.piece_type
        
        if piece_type == chess.PAWN:
            return self.PAWN_TABLE[square]
        elif piece_type == chess.KNIGHT:
            return self.KNIGHT_TABLE[square]
        elif piece_type == chess.BISHOP:
            return self.BISHOP_TABLE[square]
        elif piece_type == chess.ROOK:
            return self.ROOK_TABLE[square]
        elif piece_type == chess.QUEEN:
            return self.QUEEN_TABLE[square]
        elif piece_type == chess.KING:
            return self.KING_EG_TABLE[square] if is_endgame else self.KING_MG_TABLE[square]
        
        return 0
    
    def is_endgame(self, board: chess.Board) -> bool:
        """Détermine si on est en fin de partie"""
        queens = len(board.pieces(chess.QUEEN, chess.WHITE)) + len(board.pieces(chess.QUEEN, chess.BLACK))
        minors = (len(board.pieces(chess.KNIGHT, chess.WHITE)) + 
                 len(board.pieces(chess.BISHOP, chess.WHITE)) +
                 len(board.pieces(chess.KNIGHT, chess.BLACK)) + 
                 len(board.pieces(chess.BISHOP, chess.BLACK)))
        
        return queens == 0 or (queens == 2 and minors <= 2)
    
    def evaluate_board(self, board: chess.Board) -> int:
        """Évalue une position (positif = avantage blancs, négatif = avantage noirs)"""
        if board.is_checkmate():
            return -30000 if board.turn else 30000
        
        if board.is_stalemate() or board.is_insufficient_material():
            return 0
        
        score = 0
        is_eg = self.is_endgame(board)
        
        # Évaluation matérielle + positionnelle
        for square in chess.SQUARES:
            piece = board.piece_at(square)
            if piece:
                material_value = self.PIECE_VALUES[piece.piece_type]
                position_value = self.get_position_value(piece, square, is_eg)
                piece_score = material_value + position_value
                
                score += piece_score if piece.color == chess.WHITE else -piece_score
        
        # Bonus mobilité
        board.turn = chess.WHITE
        white_mobility = board.legal_moves.count()
        board.turn = chess.BLACK
        black_mobility = board.legal_moves.count()
        board.turn = not board.turn
        
        score += (white_mobility - black_mobility) * 10
        
        # Pénalité pour roi exposé en milieu de partie
        if not is_eg:
            white_king_sq = board.king(chess.WHITE)
            black_king_sq = board.king(chess.BLACK)
            
            if white_king_sq:
                white_king_safety = len(list(board.attacks(white_king_sq)))
                score -= white_king_safety * 5
            
            if black_king_sq:
                black_king_safety = len(list(board.attacks(black_king_sq)))
                score += black_king_safety * 5
        
        return score
    
    def order_moves(self, board: chess.Board, moves: list) -> list:
        """Ordonne les coups pour optimiser l'élagage alpha-beta"""
        def move_priority(move):
            score = 0
            
            # Prioriser les captures
            if board.is_capture(move):
                victim = board.piece_at(move.to_square)
                attacker = board.piece_at(move.from_square)
                if victim and attacker:
                    # MVV-LVA (Most Valuable Victim - Least Valuable Attacker)
                    score += 10000 + self.PIECE_VALUES[victim.piece_type] - self.PIECE_VALUES[attacker.piece_type]
            
            # Prioriser les échecs
            board.push(move)
            if board.is_check():
                score += 5000
            board.pop()
            
            # Prioriser les promotions
            if move.promotion:
                score += 8000
            
            return -score  # Négatif car on veut trier décroissant
        
        return sorted(moves, key=move_priority)
    
    def alpha_beta(self, board: chess.Board, depth: int, alpha: int, beta: int, 
                   maximizing: bool) -> Tuple[int, Optional[chess.Move]]:
        """Algorithme Alpha-Beta avec transposition table"""
        self.nodes_searched += 1
        
        # Vérifier la table de transposition
        board_hash = board.fen()
        if board_hash in self.transposition_table:
            stored_depth, stored_score, stored_move = self.transposition_table[board_hash]
            if stored_depth >= depth:
                return stored_score, stored_move
        
        # Condition d'arrêt
        if depth == 0 or board.is_game_over():
            score = self.evaluate_board(board)
            return score, None
        
        legal_moves = list(board.legal_moves)
        if not legal_moves:
            return self.evaluate_board(board), None
        
        # Ordonner les coups
        legal_moves = self.order_moves(board, legal_moves)
        
        best_move = legal_moves[0]
        
        if maximizing:
            max_eval = float('-inf')
            for move in legal_moves:
                board.push(move)
                eval_score, _ = self.alpha_beta(board, depth - 1, alpha, beta, False)
                board.pop()
                
                if eval_score > max_eval:
                    max_eval = eval_score
                    best_move = move
                
                alpha = max(alpha, eval_score)
                if beta <= alpha:
                    break  # Élagage beta
            
            # Stocker dans la table de transposition
            self.transposition_table[board_hash] = (depth, max_eval, best_move)
            return max_eval, best_move
        else:
            min_eval = float('inf')
            for move in legal_moves:
                board.push(move)
                eval_score, _ = self.alpha_beta(board, depth - 1, alpha, beta, True)
                board.pop()
                
                if eval_score < min_eval:
                    min_eval = eval_score
                    best_move = move
                
                beta = min(beta, eval_score)
                if beta <= alpha:
                    break  # Élagage alpha
            
            # Stocker dans la table de transposition
            self.transposition_table[board_hash] = (depth, min_eval, best_move)
            return min_eval, best_move
    
    def get_best_move(self, fen: str) -> str:
        """Retourne le meilleur coup au format UCI"""
        self.nodes_searched = 0
        self.transposition_table.clear()
        
        board = chess.Board(fen)
        
        if board.is_game_over():
            raise ValueError("Partie terminée")
        
        maximizing = board.turn == chess.WHITE
        _, best_move = self.alpha_beta(board, self.max_depth, float('-inf'), float('inf'), maximizing)
        
        if best_move is None:
            # Fallback : coup aléatoire
            legal_moves = list(board.legal_moves)
            best_move = random.choice(legal_moves) if legal_moves else None
        
        print(f"🧠 Nœuds explorés: {self.nodes_searched:,} | Profondeur: {self.max_depth}")
        
        return best_move.uci() if best_move else None


# Fonction utilitaire pour l'API
def get_ai_move_engine(fen: str, skill_level: int = 3) -> str:
    """
    Interface simplifiée pour obtenir un coup de l'IA
    
    Args:
        fen: Position FEN
        skill_level: 1-5 (1=faible, 5=très fort)
    
    Returns:
        Coup au format UCI (ex: "e2e4")
    """
    ai = ChessAI(skill_level=skill_level)
    return ai.get_best_move(fen)


# Vue Django pour l'endpoint API
@csrf_exempt
def get_ai_move(request):
    """
    Endpoint API pour obtenir un coup de l'IA
    
    POST /api/game/ai-move/
    Body: {
        "fen": "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
        "skill_level": 3
    }
    """
    if request.method != 'POST':
        return JsonResponse({'error': 'Method not allowed'}, status=405)
    
    try:
        data = json.loads(request.body)
        fen = data.get('fen')
        skill_level = data.get('skill_level', 3)
        
        if not fen:
            return JsonResponse({'error': 'FEN position required'}, status=400)
        
        # Valider skill_level
        if not isinstance(skill_level, int) or skill_level < 1 or skill_level > 5:
            skill_level = 3
        
        # Obtenir le coup de l'IA
        move = get_ai_move_engine(fen, skill_level)
        
        if not move:
            return JsonResponse({'error': 'No legal move available'}, status=400)
        
        return JsonResponse({
            'move': move,
            'skill_level': skill_level
        })
    
    except ValueError as e:
        return JsonResponse({'error': str(e)}, status=400)
    except Exception as e:
        return JsonResponse({'error': f'Internal error: {str(e)}'}, status=500)