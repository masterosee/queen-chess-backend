# game/ai_views.py
from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status
import chess
import random

@api_view(['POST'])
def get_ai_move(request):
    """
    IA d'échecs sans Stockfish (compatible plan FREE Render)
    Utilise un algorithme d'évaluation pour choisir les meilleurs coups
    """
    try:
        fen = request.data.get('fen')
        skill_level = int(request.data.get('skill_level', 3))
        
        if not fen:
            return Response({'error': 'FEN requis'}, status=status.HTTP_400_BAD_REQUEST)
        
        print(f"🤖 IA Niveau {skill_level} - Position: {fen[:30]}...")
        
        board = chess.Board(fen)
        legal_moves = list(board.legal_moves)
        
        if not legal_moves:
            return Response({'error': 'Aucun coup légal'}, status=status.HTTP_400_BAD_REQUEST)
        
        # Sélectionner le coup selon le niveau
        best_move = _select_move_by_level(board, legal_moves, skill_level)
        
        print(f"✅ Coup choisi: {best_move.uci()}")
        
        return Response({
            'success': True,
            'move': best_move.uci(),
            'skill_level': skill_level
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"❌ Erreur IA: {e}")
        import traceback
        traceback.print_exc()
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


def _select_move_by_level(board, legal_moves, skill_level):
    """Sélectionne un coup selon le niveau de difficulté"""
    
    if skill_level == 1:
        # Niveau 1: Coups aléatoires (débutant)
        return random.choice(legal_moves)
    
    # Évaluer tous les coups possibles
    move_scores = []
    for move in legal_moves:
        board.push(move)
        
        # Évaluation de la position après le coup
        if skill_level >= 4:
            # Niveaux 4-5: Chercher 2 coups à l'avance
            score = -_minimax(board, depth=2, alpha=-999999, beta=999999, maximizing=False)
        else:
            # Niveaux 2-3: Évaluation simple
            score = _evaluate_position(board)
        
        board.pop()
        move_scores.append((move, score))
    
    # Trier par score (meilleur en premier)
    move_scores.sort(key=lambda x: x[1], reverse=True)
    
    if skill_level == 5:
        # Niveau 5 Expert: TOUJOURS le meilleur coup
        return move_scores[0][0]
    elif skill_level == 4:
        # Niveau 4 Difficile: Top 2-3 coups
        top_moves = move_scores[:min(3, len(move_scores))]
        weights = [3, 2, 1][:len(top_moves)]
        return random.choices([m[0] for m in top_moves], weights=weights)[0]
    elif skill_level == 3:
        # Niveau 3 Moyen: Top 5 coups
        top_moves = move_scores[:min(5, len(move_scores))]
        return random.choice([m[0] for m in top_moves])
    else:  # skill_level == 2
        # Niveau 2 Facile: Top 10 coups
        top_moves = move_scores[:min(10, len(move_scores))]
        return random.choice([m[0] for m in top_moves])


def _minimax(board, depth, alpha, beta, maximizing):
    """Algorithme minimax avec élagage alpha-beta"""
    if depth == 0 or board.is_game_over():
        return _evaluate_position(board)
    
    legal_moves = list(board.legal_moves)
    
    if maximizing:
        max_eval = -999999
        for move in legal_moves:
            board.push(move)
            eval_score = _minimax(board, depth - 1, alpha, beta, False)
            board.pop()
            max_eval = max(max_eval, eval_score)
            alpha = max(alpha, eval_score)
            if beta <= alpha:
                break  # Élagage beta
        return max_eval
    else:
        min_eval = 999999
        for move in legal_moves:
            board.push(move)
            eval_score = _minimax(board, depth - 1, alpha, beta, True)
            board.pop()
            min_eval = min(min_eval, eval_score)
            beta = min(beta, eval_score)
            if beta <= alpha:
                break  # Élagage alpha
        return min_eval


def _evaluate_position(board):
    """
    Évalue la position de l'échiquier
    Score positif = avantage pour le joueur au trait
    """
    if board.is_checkmate():
        return -99999  # Échec et mat = très mauvais
    
    if board.is_stalemate() or board.is_insufficient_material():
        return 0  # Pat = égalité
    
    # Valeurs des pièces (centipawns)
    piece_values = {
        chess.PAWN: 100,
        chess.KNIGHT: 320,
        chess.BISHOP: 330,
        chess.ROOK: 500,
        chess.QUEEN: 900,
        chess.KING: 20000
    }
    
    # Tables de position pour les pions (encourage avancement)
    pawn_table = [
        0,  0,  0,  0,  0,  0,  0,  0,
        50, 50, 50, 50, 50, 50, 50, 50,
        10, 10, 20, 30, 30, 20, 10, 10,
        5,  5, 10, 25, 25, 10,  5,  5,
        0,  0,  0, 20, 20,  0,  0,  0,
        5, -5,-10,  0,  0,-10, -5,  5,
        5, 10, 10,-20,-20, 10, 10,  5,
        0,  0,  0,  0,  0,  0,  0,  0
    ]
    
    # Compter le matériel et bonus position
    score = 0
    for square in chess.SQUARES:
        piece = board.piece_at(square)
        if piece:
            # Valeur de base de la pièce
            value = piece_values[piece.piece_type]
            
            # Bonus de position pour les pions
            if piece.piece_type == chess.PAWN:
                if piece.color == chess.WHITE:
                    value += pawn_table[square]
                else:
                    value += pawn_table[63 - square]
            
            # Ajouter au score
            if piece.color == board.turn:
                score += value
            else:
                score -= value
    
    # Bonus mobilité (nombre de coups légaux)
    mobility = len(list(board.legal_moves))
    score += mobility * 10
    
    # Bonus contrôle du centre
    center_squares = [chess.D4, chess.D5, chess.E4, chess.E5]
    for square in center_squares:
        piece = board.piece_at(square)
        if piece and piece.color == board.turn:
            score += 30
    
    # Pénalité si le roi est exposé
    king_square = board.king(board.turn)
    if king_square:
        king_attackers = len(board.attackers(not board.turn, king_square))
        score -= king_attackers * 50
    
    return score