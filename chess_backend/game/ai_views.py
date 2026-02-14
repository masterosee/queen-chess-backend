"""
Moteur d'IA d'échecs avec DUAL ENGINE
🔥 Alpha-Beta (Python) + Stockfish
"""
import chess
import random
import json
from typing import Tuple, Optional, Dict
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.utils import timezone
from .models import PlayerProfile
import os

# ============================================================================
# ALPHA-BETA ENGINE (Python original)
# ============================================================================

class ChessAI:
    """Moteur d'échecs avec Alpha-Beta pruning et évaluation positionnelle avancée"""
    
    # Tables de valeurs positionnelles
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

    KING_MG_TABLE = [
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -20,-30,-30,-40,-40,-30,-30,-20,
        -10,-20,-20,-20,-20,-20,-20,-10,
        20, 20,  0,  0,  0,  0, 20, 20,
        20, 30, 10,  0,  0, 10, 30, 20
    ]

    KING_EG_TABLE = [
        -50,-40,-30,-20,-20,-30,-40,-50,
        -30,-20,-10,  0,  0,-10,-20,-30,
        -30,-10, 20, 30, 30, 20,-10,-30,
        -30,-10, 30, 40, 40, 30,-10,-30,
        -30,-10, 30, 40, 40, 30,-10,-30,
        -30,-10, 20, 30, 30, 20,-10,-30,
        -30,-30,  0,  0,  0,  0,-30,-30,
        -50,-30,-30,-30,-30,-30,-30,-50
    ]
    
    PIECE_VALUES = {
        chess.PAWN: 100,
        chess.KNIGHT: 320,
        chess.BISHOP: 330,
        chess.ROOK: 500,
        chess.QUEEN: 900,
        chess.KING: 20000
    }

    def __init__(self, skill_level: int = 3):
        self.depth_map = {1: 1, 2: 2, 3: 2, 4: 3, 5: 3}
        self.max_depth = self.depth_map.get(skill_level, 2)
        self.transposition_table: Dict[str, Tuple[int, int, Optional[chess.Move]]] = {}
        self.nodes_searched = 0

    def get_position_value(self, piece: chess.Piece, square: int, is_endgame: bool) -> int:
        if piece.color == chess.BLACK:
            square = 63 - square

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
        queens = len(board.pieces(chess.QUEEN, chess.WHITE)) + len(board.pieces(chess.QUEEN, chess.BLACK))
        minors = (len(board.pieces(chess.KNIGHT, chess.WHITE)) +
                 len(board.pieces(chess.BISHOP, chess.WHITE)) +
                 len(board.pieces(chess.KNIGHT, chess.BLACK)) +
                 len(board.pieces(chess.BISHOP, chess.BLACK)))

        return queens == 0 or (queens == 2 and minors <= 2)

    def evaluate_board(self, board: chess.Board) -> int:
        if board.is_checkmate():
            return -30000 if board.turn else 30000

        if board.is_stalemate() or board.is_insufficient_material():
            return 0

        score = 0
        is_eg = self.is_endgame(board)

        for square in chess.SQUARES:
            piece = board.piece_at(square)
            if piece:
                material_value = self.PIECE_VALUES[piece.piece_type]
                position_value = self.get_position_value(piece, square, is_eg)
                piece_score = material_value + position_value

                score += piece_score if piece.color == chess.WHITE else -piece_score

        board.turn = chess.WHITE
        white_mobility = board.legal_moves.count()
        board.turn = chess.BLACK
        black_mobility = board.legal_moves.count()
        board.turn = not board.turn

        score += (white_mobility - black_mobility) * 10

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
        def move_priority(move):
            score = 0

            if board.is_capture(move):
                victim = board.piece_at(move.to_square)
                attacker = board.piece_at(move.from_square)
                if victim and attacker:
                    score += 10000 + self.PIECE_VALUES[victim.piece_type] - self.PIECE_VALUES[attacker.piece_type]

            board.push(move)
            if board.is_check():
                score += 5000
            board.pop()

            if move.promotion:
                score += 8000

            return -score

        return sorted(moves, key=move_priority)
    
    def alpha_beta(self, board: chess.Board, depth: int, alpha: int, beta: int,
                maximizing: bool) -> Tuple[int, Optional[chess.Move]]:
        self.nodes_searched += 1

        board_hash = board.fen()
        if board_hash in self.transposition_table:
            stored_depth, stored_score, stored_move = self.transposition_table[board_hash]
            if stored_depth >= depth:
                return stored_score, stored_move

        if depth == 0 or board.is_game_over():
            score = self.evaluate_board(board)
            return score, None

        legal_moves = list(board.legal_moves)
        if not legal_moves:
            return self.evaluate_board(board), None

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
                    break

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
                    break

            self.transposition_table[board_hash] = (depth, min_eval, best_move)
            return min_eval, best_move

    def get_best_move(self, fen: str) -> str:
        self.nodes_searched = 0
        self.transposition_table.clear()

        board = chess.Board(fen)

        if board.is_game_over():
            raise ValueError("Partie terminée")

        maximizing = board.turn == chess.WHITE
        _, best_move = self.alpha_beta(board, self.max_depth, float('-inf'), float('inf'), maximizing)

        if best_move is None:
            legal_moves = list(board.legal_moves)
            best_move = random.choice(legal_moves) if legal_moves else None

        print(f"🧠 Alpha-Beta - Nœuds: {self.nodes_searched:,} | Profondeur: {self.max_depth}")

        return best_move.uci() if best_move else None


# ============================================================================
# STOCKFISH ENGINE
# ============================================================================

try:
    from stockfish import Stockfish
    STOCKFISH_AVAILABLE = True
except ImportError:
    STOCKFISH_AVAILABLE = False
    print("⚠️ Stockfish non disponible - package non installé")

STOCKFISH_LEVELS = {
    1: {"depth": 1, "skill_level": 0},
    2: {"depth": 5, "skill_level": 5},
    3: {"depth": 10, "skill_level": 10},
    4: {"depth": 15, "skill_level": 15},
    5: {"depth": 20, "skill_level": 20},
}

class StockfishAI:
    """Wrapper pour Stockfish avec gestion des niveaux"""
    
    def __init__(self, skill_level: int = 3):
        if not STOCKFISH_AVAILABLE:
            raise ImportError("Package stockfish non installé. Utilisez: pip install stockfish")
        
        self.skill_level = skill_level
        
        # 🔥 DÉTECTION AUTOMATIQUE Windows vs Linux
        import platform
        import shutil
        
        if platform.system() == 'Windows':
            # Windows : Chemin local
            stockfish_path = r"C:\stockfish\stockfish-windows-x86-64-avx2.exe"
        else:
            # Linux (Koyeb) : Chemin système
            stockfish_path = shutil.which('stockfish') or '/usr/games/stockfish'
        
        if not os.path.exists(stockfish_path):
            raise FileNotFoundError(
                f"❌ Stockfish non trouvé à: {stockfish_path}\n"
                "Sur Linux : apt-get install stockfish\n"
                "Sur Windows : Téléchargez depuis https://stockfishchess.org/download/"
            )
        
        params = STOCKFISH_LEVELS.get(skill_level, STOCKFISH_LEVELS[3])
        
        self.stockfish = Stockfish(
            path=stockfish_path,
            depth=params["depth"],
            parameters={
                "Threads": 2,
                "Hash": 128,
                "UCI_LimitStrength": True,
                "UCI_Elo": self._get_elo_rating(skill_level),
                "Skill Level": params["skill_level"],
            }
        )
        
        print(f"✅ Stockfish initialisé - Niveau {skill_level} (ELO ~{self._get_elo_rating(skill_level)})")
        print(f"📍 Chemin: {stockfish_path}")
    
    def _get_elo_rating(self, level):
        elo_map = {1: 800, 2: 1200, 3: 1400, 4: 1800, 5: 2200}
        return elo_map.get(level, 1400)
    
    def get_best_move(self, fen: str) -> str:
        try:
            self.stockfish.set_fen_position(fen)
            
            if not self.stockfish.is_fen_valid(fen):
                raise ValueError("Position FEN invalide")
            
            best_move = self.stockfish.get_best_move()
            
            if not best_move:
                raise ValueError("Aucun coup disponible")
            
            print(f"🧠 Stockfish (Niveau {self.skill_level}): {best_move}")
            return best_move
            
        except Exception as e:
            print(f"❌ Erreur Stockfish: {e}")
            raise


# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

def check_user_premium_access(profile):
    """Vérifie si l'utilisateur a accès premium"""
    if profile.subscription_type not in ['PREMIUM', 'STUDENT']:
        return False
    
    if profile.subscription_expires is None:
        return True
    
    return profile.subscription_expires > timezone.now()


# ============================================================================
# API ENDPOINT
# ============================================================================

@csrf_exempt
def get_ai_move(request):
    """
    🔥 Endpoint API avec DUAL ENGINE
    
    POST /api/game/ai-move/
    Body: {
        "fen": "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
        "skill_level": 3,
        "player_color": "white",
        "username": "John",
        "engine_type": "stockfish"  // 🆕 "alpha-beta" ou "stockfish"
    }
    
    Returns: {
        "success": true,
        "moves": ["e7e5", "g8f6"],
        "final_fen": "...",
        "moves_count": 2,
        "engine": "stockfish"
    }
    
    🔒 RESTRICTION:
    - FREE: Niveaux 1-2 ✅
    - PREMIUM/STUDENT: Tous les niveaux (1-5)
    """
    if request.method != 'POST':
        return JsonResponse({'error': 'Method not allowed'}, status=405)

    try:
        data = json.loads(request.body)
        initial_fen = data.get('fen')
        skill_level = data.get('skill_level', 3)
        player_color = data.get('player_color', 'white')
        username = data.get('username')
        engine_type = data.get('engine_type', 'stockfish')  # 🆕 Par défaut Stockfish

        # VALIDATION
        if not username:
            return JsonResponse({
                'error': 'Username requis',
                'code': 'USERNAME_REQUIRED'
            }, status=400)

        if not initial_fen:
            return JsonResponse({'error': 'FEN position required'}, status=400)

        # Valider engine_type
        if engine_type not in ['alpha-beta', 'stockfish']:
            engine_type = 'stockfish'

        # Vérifier disponibilité Stockfish
        if engine_type == 'stockfish' and not STOCKFISH_AVAILABLE:
            print("⚠️ Stockfish demandé mais non disponible, basculement vers Alpha-Beta")
            engine_type = 'alpha-beta'

        if not isinstance(skill_level, int) or skill_level < 1 or skill_level > 5:
            skill_level = 3

        if player_color not in ['white', 'black']:
            player_color = 'white'

        # 🔒 VÉRIFICATION PREMIUM
        print(f"\n{'='*60}")
        print(f"🔐 VÉRIFICATION ACCÈS PREMIUM - {engine_type.upper()}")
        print(f"{'='*60}")
        print(f"👤 Username: {username}")
        print(f"🎯 Niveau demandé: {skill_level}")
        print(f"🤖 Moteur: {engine_type}")
        
        profile, created = PlayerProfile.objects.get_or_create(
            username=username,
            defaults={'subscription_type': 'FREE'}
        )
        
        if created:
            print(f"🆕 Nouveau profil créé - Abonnement: FREE")
        else:
            print(f"✅ Profil trouvé - Abonnement: {profile.subscription_type}")
            print(f"📅 Date expiration: {profile.subscription_expires or 'Illimité'}")
        
        is_premium = check_user_premium_access(profile)
        print(f"💎 Statut Premium: {'OUI' if is_premium else 'NON'}")
        
        if skill_level >= 3 and not is_premium:
            level_names = {1: 'Débutant', 2: 'Facile', 3: 'Moyen', 4: 'Difficile', 5: 'Expert'}
            level_name = level_names.get(skill_level, 'Inconnu')
            
            print(f"🚫 ACCÈS REFUSÉ - Niveau {skill_level} ({level_name}) réservé aux abonnés")
            print(f"{'='*60}\n")
            
            return JsonResponse({
                'error': f'Niveau {level_name} réservé aux abonnés Premium/Student',
                'code': 'PREMIUM_REQUIRED',
                'current_subscription': profile.subscription_type,
                'max_free_level': 2,
                'requested_level': skill_level,
                'requested_level_name': level_name,
                'message': 'Abonnez-vous pour accéder aux niveaux avancés',
                'free_levels': ['Débutant (1)', 'Facile (2)'],
                'premium_levels': ['Moyen (3)', 'Difficile (4)', 'Expert (5)']
            }, status=403)
        
        print(f"✅ ACCÈS AUTORISÉ - Niveau {skill_level}")
        print(f"{'='*60}")

        print(f"\n{'='*60}")
        print(f"🤖 Requête IA Multi-Coups - {engine_type.upper()} - Niveau {skill_level}")
        print(f"🎮 Joueur: {player_color}")

        board = chess.Board(initial_fen)
        
        if board.is_game_over():
            return JsonResponse({'error': 'Game is over'}, status=400)

        # 🆕 SÉLECTION DU MOTEUR
        if engine_type == 'stockfish':
            ai = StockfishAI(skill_level=skill_level)
            engine_name = "Stockfish"
        else:
            ai = ChessAI(skill_level=skill_level)
            engine_name = "Alpha-Beta"

        # LOGIQUE MULTI-COUPS
        ai_moves = []
        max_moves = 50

        print(f"🔄 Début séquence IA {engine_name}...")

        while not board.is_game_over() and len(ai_moves) < max_moves:
            current_turn = "Blancs" if board.turn == chess.WHITE else "Noirs"
            print(f"\n🎯 Tour {len(ai_moves) + 1} - {current_turn}")

            player_is_white = player_color == 'white'
            
            if (player_is_white and board.turn == chess.WHITE) or \
               (not player_is_white and board.turn == chess.BLACK):
                print(f"✋ Tour du joueur ({player_color}) - Fin séquence")
                break

            current_fen = board.fen()
            
            try:
                move_uci = ai.get_best_move(current_fen)
                
                if not move_uci:
                    print("❌ Aucun coup disponible")
                    break

                move = chess.Move.from_uci(move_uci)
                if move in board.legal_moves:
                    board.push(move)
                    ai_moves.append(move_uci)
                    print(f"✅ {engine_name} joue: {move_uci}")
                else:
                    print(f"❌ Coup illégal: {move_uci}")
                    break

            except Exception as e:
                print(f"❌ Erreur calcul coup: {e}")
                break

        final_fen = board.fen()
        
        print(f"\n📊 RÉSULTAT FINAL:")
        print(f"   Coups IA: {len(ai_moves)}")
        print(f"   Moteur: {engine_name}")
        print(f"{'='*60}\n")

        if not ai_moves:
            return JsonResponse({
                'error': 'No AI moves could be made'
            }, status=400)

        return JsonResponse({
            'success': True,
            'moves': ai_moves,
            'final_fen': final_fen,
            'skill_level': skill_level,
            'moves_count': len(ai_moves),
            'engine': engine_name
        })

    except FileNotFoundError as e:
        print(f"❌ Stockfish non trouvé: {e}")
        return JsonResponse({
            'error': 'Stockfish engine not found',
            'message': str(e)
        }, status=500)
    except ValueError as e:
        print(f"❌ Erreur validation: {e}")
        return JsonResponse({'error': str(e)}, status=400)
    except Exception as e:
        print(f"❌ Erreur inattendue: {e}")
        import traceback
        traceback.print_exc()
        return JsonResponse({'error': f'Internal error: {str(e)}'}, status=500)