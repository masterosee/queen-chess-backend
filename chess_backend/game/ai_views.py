# game/ai_views.py
from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status
import chess
import chess.engine
import os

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
            return Response({'error': 'FEN requis'}, status=status.HTTP_400_BAD_REQUEST)
        
        # Configuration selon niveau
        config = {
            1: {'depth': 5, 'time': 0.1, 'skill': 0},    # Très facile
            2: {'depth': 8, 'time': 0.3, 'skill': 5},    # Facile
            3: {'depth': 12, 'time': 0.8, 'skill': 10},  # Moyen
            4: {'depth': 16, 'time': 1.5, 'skill': 15},  # Difficile
            5: {'depth': 20, 'time': 3.0, 'skill': 20},  # Expert INVINCIBLE
        }
        
        settings = config.get(skill_level, config[3])
        
        print(f"🤖 IA Niveau {skill_level}: depth={settings['depth']}, time={settings['time']}s")
        
        # Charger la position
        board = chess.Board(fen)
        
        # Lancer Stockfish
        engine = chess.engine.SimpleEngine.popen_uci("/usr/games/stockfish")
        
        # Configurer le niveau
        engine.configure({"Skill Level": settings['skill']})
        
        # Calculer le meilleur coup
        result = engine.play(
            board,
            chess.engine.Limit(
                depth=settings['depth'],
                time=settings['time']
            )
        )
        
        engine.quit()
        
        best_move = result.move.uci()
        
        print(f"✅ Meilleur coup: {best_move}")
        
        return Response({
            'success': True,
            'move': best_move,
            'skill_level': skill_level
        }, status=status.HTTP_200_OK)
        
    except ValueError as e:
        return Response({'error': f'FEN invalide: {str(e)}'}, status=status.HTTP_400_BAD_REQUEST)
    except Exception as e:
        print(f"❌ Erreur IA: {e}")
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)