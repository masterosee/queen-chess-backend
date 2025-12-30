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
    elif os.path.exists("/nix/store"):
        # Replit avec Nix
        import shutil
        path = shutil.which("stockfish")
        if path:
            return path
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
            
            # Obtenir la version de Stockfish
            stockfish_info = engine.id
            stockfish_name = stockfish_info.get("name", "Stockfish")
            print(f"✅ Moteur démarré: {stockfish_name}")
            
        except Exception as e:
            print(f"❌ Erreur démarrage moteur: {e}")
            return Response({
                'success': False,
                'error': f'Erreur moteur: {str(e)}'
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        
        # Configuration ULTRA OPTIMISÉE par niveau
        # Temps TRIPLÉS pour compenser la lenteur du serveur et la vieille version
        try:
            if skill_level == 1:  # Très facile (débutant absolu)
                engine.configure({
                    "UCI_LimitStrength": True,
                    "UCI_Elo": 600,  # Plus faible
                    "Skill Level": 0,
                    "Contempt": 0
                })
                limit = chess.engine.Limit(depth=3, time=1.5)
                print("⚙️ Config: Elo 600, Profondeur 3, Temps 1.5s")
                
            elif skill_level == 2:  # Facile (enfant/débutant)
                engine.configure({
                    "UCI_LimitStrength": True,
                    "UCI_Elo": 1000,  # Réduit
                    "Skill Level": 3,
                    "Contempt": 0
                })
                limit = chess.engine.Limit(depth=6, time=3.0)
                print("⚙️ Config: Elo 1000, Profondeur 6, Temps 3s")
                
            elif skill_level == 3:  # Moyen (joueur intermédiaire)
                engine.configure({
                    "UCI_LimitStrength": True,
                    "UCI_Elo": 1500,
                    "Skill Level": 8,
                    "Contempt": 10
                })
                limit = chess.engine.Limit(depth=12, time=6.0)
                print("⚙️ Config: Elo 1500, Profondeur 12, Temps 6s")
                
            elif skill_level == 4:  # Difficile (joueur avancé)
                engine.configure({
                    "UCI_LimitStrength": True,
                    "UCI_Elo": 2200,
                    "Skill Level": 15,
                    "Contempt": 20
                })
                limit = chess.engine.Limit(depth=18, time=10.0)
                print("⚙️ Config: Elo 2200, Profondeur 18, Temps 10s")
                
            else:  # Niveau 5 - Expert (ULTRA FORT) 🔥
                engine.configure({
                    "UCI_LimitStrength": False,  # SANS LIMITE !
                    "Skill Level": 20,
                    "Hash": 256,  # Mémoire pour analyse
                    "Threads": 2,  # Multi-thread
                    "Contempt": 24,  # Joue pour gagner
                    "MultiPV": 1  # Meilleur coup uniquement
                })
                limit = chess.engine.Limit(depth=22, time=15.0)  # 🔥 ANALYSE PROFONDE
                print("⚙️ Config: MAXIMUM POWER 🔥")
                print("   - Profondeur: 22 coups")
                print("   - Temps: 15 secondes")
                print("   - Hash: 256 MB")
                print("   - Threads: 2")
            
            # Calculer le meilleur coup
            print("🧠 Calcul en cours...")
            result = engine.play(board, limit)
            move_uci = result.move.uci()
            
            # Analyser la position pour obtenir le score (optionnel)
            try:
                info = engine.analyse(board, chess.engine.Limit(time=0.5))
                score = info.get("score")
                if score:
                    print(f"📊 Évaluation: {score.relative}")
            except:
                pass
            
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