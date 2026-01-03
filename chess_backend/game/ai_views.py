from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status
import requests
import chess

@api_view(['POST'])
def get_ai_move(request):
    """
    Obtenir le meilleur coup via Lichess Cloud Eval API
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
        
        # Convertir niveau en profondeur pour Lichess
        depth_map = {1: 5, 2: 8, 3: 12, 4: 16, 5: 20}
        depth = depth_map.get(skill_level, 12)
        
        print(f"🌐 Appel Lichess API (profondeur: {depth})...")
        
        # Appeler Lichess Cloud Eval
        try:
            response = requests.get(
                'https://lichess.org/api/cloud-eval',
                params={'fen': fen, 'multiPv': 1},
                timeout=10
            )
            
            if response.status_code == 200:
                data = response.json()
                
                if 'pvs' in data and len(data['pvs']) > 0:
                    best_move = data['pvs'][0]['moves'].split()[0]
                    print(f"✅ Coup calculé: {best_move}")
                    print(f"{'='*60}\n")
                    
                    return Response({
                        'success': True,
                        'move': best_move,
                        'skill_level': skill_level
                    }, status=status.HTTP_200_OK)
                else:
                    print("⚠️ Pas de coup trouvé dans la réponse Lichess")
            else:
                print(f"❌ Lichess API erreur: {response.status_code}")
        
        except requests.Timeout:
            print("⏱️ Timeout Lichess API")
        except Exception as e:
            print(f"❌ Erreur Lichess: {e}")
        
        # Fallback: coup aléatoire légal si Lichess échoue
        print("🎲 Fallback: coup aléatoire")
        legal_moves = list(board.legal_moves)
        if legal_moves:
            import random
            move = random.choice(legal_moves)
            move_uci = move.uci()
            print(f"✅ Coup aléatoire: {move_uci}")
            print(f"{'='*60}\n")
            
            return Response({
                'success': True,
                'move': move_uci,
                'skill_level': skill_level
            }, status=status.HTTP_200_OK)
        
        return Response({
            'success': False,
            'error': 'Aucun coup disponible'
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