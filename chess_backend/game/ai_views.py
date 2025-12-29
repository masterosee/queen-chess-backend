from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status
import chess
import os

# Détection automatique du chemin Stockfish
def get_stockfish_path():
    """Détecte automatiquement le chemin de Stockfish"""
    if os.path.exists("/usr/games/stockfish"):
        return "/usr/games/stockfish"  # Linux (Render)
    elif os.path.exists("/usr/local/bin/stockfish"):
        return "/usr/local/bin/stockfish"  # Linux alternatif
    elif os.path.exists("C:/stockfish/stockfish.exe"):
        return "C:/stockfish/stockfish.exe"  # Windows local
    else:
        # Chercher dans le PATH
        import shutil
        path = shutil.which("stockfish")
        if path:
            return path
        raise FileNotFoundError("❌ Stockfish introuvable sur ce système")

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
        
        print(f"\n{'='*60}")
        print(f"🤖 Requête IA - Niveau {skill_level}")
        print(f"📊 Position FEN: {fen[:40]}...")
        
        # Valider le FEN
        try:
            board = chess.Board(fen)
        except ValueError as e:
            print(f"❌ FEN invalide: {e}")
            return Response({
                'success': False,
                'error': f'FEN invalide: {str(e)}'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        if board.is_game_over():
            print("⚠️ Partie terminée")
            return Response({
                'success': False,
                'error': 'Partie terminée'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        # Trouver Stockfish
        try:
            stockfish_path = get_stockfish_path()
            print(f"✅ Stockfish trouvé: {stockfish_path}")
        except FileNotFoundError as e:
            print(f"❌ {e}")
            return Response({
                'success': False,
                'error': 'Moteur IA non disponible sur ce serveur'
            }, status=status.HTTP_503_SERVICE_UNAVAILABLE)
        
        # Ouvrir le moteur
        try:
            import chess.engine
            engine = chess.engine.SimpleEngine.popen_uci(stockfish_path)
            print(f"✅ Moteur démarré")
        except Exception as e:
            print(f"❌ Erreur démarrage moteur: {e}")
            return Response({
                'success': False,
                'error': f'Erreur moteur: {str(e)}'
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        
        # Configuration OPTIMALE par niveau
        try:
            if skill_level == 1:  # Très facile (débutant)
                engine.configure({
                    "UCI_LimitStrength": True,
                    "UCI_Elo": 800,
                    "Skill Level": 0
                })
                limit = chess.engine.Limit(depth=5, time=1.0)
                print("⚙️ Config: Elo 800, Profondeur 5, Temps 1s")
                
            elif skill_level == 2:  # Facile (enfant)
                engine.configure({
                    "UCI_LimitStrength": True,
                    "UCI_Elo": 1200,
                    "Skill Level": 5
                })
                limit = chess.engine.Limit(depth=8, time=2.0)
                print("⚙️ Config: Elo 1200, Profondeur 8, Temps 2s")
                
            elif skill_level == 3:  # Moyen (joueur club)
                engine.configure({
                    "UCI_LimitStrength": True,
                    "UCI_Elo": 1600,
                    "Skill Level": 10
                })
                limit = chess.engine.Limit(depth=12, time=3.0)
                print("⚙️ Config: Elo 1600, Profondeur 12, Temps 3s")
                
            elif skill_level == 4:  # Difficile (avancé)
                engine.configure({
                    "UCI_LimitStrength": True,
                    "UCI_Elo": 2000,
                    "Skill Level": 15
                })
                limit = chess.engine.Limit(depth=16, time=4.0)
                print("⚙️ Config: Elo 2000, Profondeur 16, Temps 4s")
                
            else:  # Expert (INVINCIBLE)
                engine.configure({
                    "UCI_LimitStrength": False,  # 🔥 SANS LIMITE !
                    "Skill Level": 20
                })
                limit = chess.engine.Limit(depth=20, time=5.0)
                print("⚙️ Config: SANS LIMITE, Profondeur 20, Temps 5s 🔥")
            
            # Calculer le meilleur coup
            print("🧠 Calcul en cours...")
            result = engine.play(board, limit)
            move_uci = result.move.uci()
            
            engine.quit()
            
            print(f"✅ Coup calculé: {move_uci}")
            print(f"{'='*60}\n")
            
            return Response({
                'success': True,
                'move': move_uci,
                'skill_level': skill_level
            }, status=status.HTTP_200_OK)
            
        except Exception as e:
            engine.quit()
            print(f"❌ Erreur calcul: {e}")
            print(f"{'='*60}\n")
            return Response({
                'success': False,
                'error': f'Erreur de calcul: {str(e)}'
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        
    except Exception as e:
        print(f"❌ Erreur inattendue: {e}")
        import traceback
        traceback.print_exc()
        print(f"{'='*60}\n")
        return Response({
            'success': False,
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)