from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status
import chess
import chess.engine

@api_view(['POST'])
def get_ai_move(request):
    try:
        fen = request.data.get('fen')
        skill_level = int(request.data.get('skill_level', 3))
        
        if not fen:
            return Response({'error': 'FEN requis'}, status=400)
        
        board = chess.Board(fen)
        engine = chess.engine.SimpleEngine.popen_uci("/usr/games/stockfish")
        
        # Configuration par niveau
        if skill_level == 1:  # Très facile (Elo 800)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 800})
            limit = chess.engine.Limit(time=0.1)
        elif skill_level == 2:  # Facile (Elo 1200)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 1200})
            limit = chess.engine.Limit(time=0.3)
        elif skill_level == 3:  # Moyen (Elo 1800)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 1800})
            limit = chess.engine.Limit(time=1.0)
        elif skill_level == 4:  # Difficile (Elo 2200)
            engine.configure({"UCI_LimitStrength": True, "UCI_Elo": 2200})
            limit = chess.engine.Limit(time=2.0)
        else:  # Expert (FULL POWER)
            # Pas de limite, pleine puissance
            limit = chess.engine.Limit(time=3.0, depth=20)
        
        result = engine.play(board, limit)
        engine.quit()
        
        return Response({
            'success': True,
            'move': result.move.uci(),
            'skill_level': skill_level
        })
        
    except Exception as e:
        print(f"❌ Erreur IA: {e}")
        return Response({'error': str(e)}, status=500)