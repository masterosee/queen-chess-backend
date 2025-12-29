from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status
import chess
import chess.engine

@api_view(['POST'])
def get_ai_move(request):
    """
    Obtenir le meilleur coup de Stockfish
    POST /api/game/ai-move/
    Body: {"fen": "...", "skill_level": 1-5}
    """
    try:
        fen = request.data.get('fen')
        skill_level = int(request.data.get('skill_level', 3))
        
        if not fen:
            return Response({
                'success': False,
                'error': 'FEN requis'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        print(f"🤖 IA Niveau {skill_level} - Position: {fen[:30]}...")
        
        board = chess.Board(fen)
        
        if board.is_game_over():
            return Response({
                'success': False,
                'error': 'Partie terminée'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        engine = chess.engine.SimpleEngine.popen_uci("/usr/games/stockfish")
        
        # Configuration par niveau - TEMPS RÉDUITS pour Render gratuit
        if skill_level == 1:  # Très facile (Elo 800)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 800})
            limit = chess.engine.Limit(time=0.1)
        elif skill_level == 2:  # Facile (Elo 1200)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 1200})
            limit = chess.engine.Limit(time=0.2)
        elif skill_level == 3:  # Moyen (Elo 1600)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 1600})
            limit = chess.engine.Limit(time=0.5)
        elif skill_level == 4:  # Difficile (Elo 2000)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 2000})
            limit = chess.engine.Limit(time=0.8)
        else:  # Expert (Elo 2400)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 2400})
            limit = chess.engine.Limit(time=1.5)
        
        result = engine.play(board, limit)
        engine.quit()
        
        move_uci = result.move.uci()
        print(f"✅ IA niveau {skill_level} a joué: {move_uci}")
        
        return Response({
            'success': True,
            'move': move_uci,
            'skill_level': skill_level
        }, status=status.HTTP_200_OK)
        
    except ValueError as e:
        print(f"❌ Erreur FEN: {e}")
        return Response({
            'success': False,
            'error': f'FEN invalide: {str(e)}'
        }, status=status.HTTP_400_BAD_REQUEST)
    except Exception as e:
        print(f"❌ Erreur IA: {e}")
        return Response({
            'success': False,
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)