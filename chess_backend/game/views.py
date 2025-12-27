# game/views.py
from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status
from .models import Game, Player, PlayerProfile, Move, ChatMessage
from PIL import Image
import os
import random
import chess
import requests
import base64
from django.conf import settings


# ══════════════════════════════════════════════════════════════════
# VUES DE JEU
# ══════════════════════════════════════════════════════════════════

@api_view(['GET'])
def test_connection(request):
    """Test de connexion à l'API"""
    return Response({
        'status': 'success',
        'message': 'API Chess Backend fonctionne correctement ! ♟️',
        'version': '1.0.0'
    }, status=status.HTTP_200_OK)


@api_view(['POST'])
def create_game(request):
    """Créer une nouvelle partie"""
    try:
        # ✅ NE PAS mettre de valeur par défaut - forcer Flutter à envoyer le username
        username = request.data.get('username')
        
        # ✅ Validation stricte
        if not username or username.strip() == '':
            return Response({
                'error': 'Le nom d\'utilisateur est requis'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        username = username.strip()  # Nettoyer les espaces
        time_per_player = request.data.get('time_per_player')
        
        print(f"\n🎮 [CREATE_GAME] Username reçu: {username}")
        
        # Créer la partie
        game = Game.objects.create(time_per_player=time_per_player)
        
        # Ajouter le joueur
        try:
            player = game.add_player(username)
        except ValueError as e:
            return Response({'error': str(e)}, status=status.HTTP_400_BAD_REQUEST)
        
        # Récupérer TOUS les joueurs
        all_players = []
        for p in game.players.all():
            player_data = {
                'id': p.id,
                'username': p.username,
                'color': p.color,
                'connected': p.connected,
            }
            
            if p.profile:
                player_data.update({
                    'avatar_color': p.profile.avatar_color,
                    'avatar_initials': p.profile.avatar_initials,
                })
            
            all_players.append(player_data)
        
        return Response({
            'success': True,
            'game_id': game.id,
            'player_id': player.id,
            'color': player.color,
            'status': game.status,
            'fen': game.fen,
            'message': f'Partie créée avec succès - Vous êtes {player.color}',
            'all_players': all_players,
            'opponent': None
        }, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f"❌ [CREATE_GAME] Erreur: {e}")
        import traceback
        traceback.print_exc()
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['POST'])
def join_game(request, game_id):
    """Rejoindre une partie existante"""
    try:
        # ✅ NE PAS mettre de valeur par défaut
        username = request.data.get('username')
        
        # ✅ Validation stricte
        if not username or username.strip() == '':
            return Response({
                'error': 'Le nom d\'utilisateur est requis'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        username = username.strip()  # Nettoyer les espaces
        
        print(f"\n🎮 [JOIN_GAME] Username reçu: {username}, Game ID: {game_id}")
        
        game = Game.objects.get(id=game_id)
        
        # Vérifier si la partie est disponible
        if game.status != 'waiting':
            return Response({
                'error': 'Cette partie n\'est pas disponible'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        # Ajouter le joueur
        try:
            player = game.add_player(username)
        except ValueError as e:
            return Response({'error': str(e)}, status=status.HTTP_400_BAD_REQUEST)
        
        # Récupérer TOUS les joueurs
        all_players = []
        for p in game.players.all():
            player_data = {
                'id': p.id,
                'username': p.username,
                'color': p.color,
                'connected': p.connected,
            }
            
            if p.profile:
                player_data.update({
                    'avatar_color': p.profile.avatar_color,
                    'avatar_initials': p.profile.avatar_initials,
                })
            
            all_players.append(player_data)
        
        # Trouver l'adversaire
        opponent = None
        for p in all_players:
            if p['username'] != username:
                opponent = p
                break
        
        return Response({
            'success': True,
            'game_id': game.id,
            'player_id': player.id,
            'color': player.color,
            'status': game.status,
            'fen': game.fen,
            'message': f'Partie rejointe avec succès - Vous êtes {player.color}',
            'all_players': all_players,
            'opponent': opponent
        }, status=status.HTTP_200_OK)
        
    except Game.DoesNotExist:
        return Response({'error': 'Partie introuvable'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f"❌ [JOIN_GAME] Erreur: {e}")
        import traceback
        traceback.print_exc()
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
@api_view(['GET'])
def get_game_details(request, game_id):
    """
    Récupère les détails d'une partie (joueurs, état, etc.)
    GET /api/game/games/{game_id}/
    """
    print(f'\n🎮 [GET_GAME_DETAILS] Demande pour partie #{game_id}')
    
    try:
        game = Game.objects.get(id=game_id)
        
        # Récupérer les joueurs
        players = Player.objects.filter(game=game)
        
        white_player = None
        black_player = None
        
        for player in players:
            if player.color == 'white':
                white_player = player.username
            elif player.color == 'black':
                black_player = player.username
        
        print(f'   ✅ Partie trouvée:')
        print(f'      - ID: {game.id}')
        print(f'      - Joueur blanc: {white_player}')
        print(f'      - Joueur noir: {black_player}')
        print(f'      - Statut: {game.status}')
        print(f'      - Tour actuel: {game.current_turn}')
        
        return Response({
            'id': game.id,
            'white_player': white_player,
            'black_player': black_player,
            'status': game.status,
            'current_turn': game.current_turn,
            'fen': game.fen,
            'created_at': game.created_at.isoformat() if hasattr(game, 'created_at') else None,
        })
    
    except Game.DoesNotExist:
        print(f'   ❌ Partie #{game_id} non trouvée')
        return Response({
            'error': 'Partie non trouvée'
        }, status=status.HTTP_404_NOT_FOUND)
    
    except Exception as e:
        print(f'   ❌ Erreur: {e}')
        import traceback
        traceback.print_exc()
        return Response({
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['POST'])
def join_game(request, game_id):
    """Rejoindre une partie existante"""
    try:
        username = request.data.get('username', 'Joueur2')
        
        game = Game.objects.get(id=game_id)
        
        # Vérifier si la partie est disponible
        if game.status != 'waiting':
            return Response({
                'error': 'Cette partie n\'est pas disponible'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        # Ajouter le joueur
        try:
            player = game.add_player(username)
        except ValueError as e:
            return Response({'error': str(e)}, status=status.HTTP_400_BAD_REQUEST)
        
        # Récupérer TOUS les joueurs
        all_players = []
        for p in game.players.all():
            player_data = {
                'id': p.id,
                'username': p.username,
                'color': p.color,
                'connected': p.connected,
            }
            
            if p.profile:
                player_data.update({
                    'avatar_color': p.profile.avatar_color,
                    'avatar_initials': p.profile.avatar_initials,
                })
            
            all_players.append(player_data)
        
        # Trouver l'adversaire
        opponent = None
        for p in all_players:
            if p['username'] != username:
                opponent = p
                break
        
        return Response({
            'success': True,
            'game_id': game.id,
            'player_id': player.id,
            'color': player.color,
            'status': game.status,
            'fen': game.fen,
            'message': f'Partie rejointe avec succès - Vous êtes {player.color}',
            'all_players': all_players,
            'opponent': opponent
        }, status=status.HTTP_200_OK)
        
    except Game.DoesNotExist:
        return Response({'error': 'Partie introuvable'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['POST'])
def make_move(request, game_id):
    """
    🔴 AMÉLIORÉ : Valider et enregistrer un coup d'échecs avec validation complète
    """
    try:
        game = Game.objects.get(id=game_id)
        
        # Récupérer les informations du coup
        from_square = request.data.get('from')
        to_square = request.data.get('to')
        promotion = request.data.get('promotion', 'q')
        player_id = request.data.get('player_id')
        
        if not all([from_square, to_square, player_id]):
            return Response({
                'error': 'Paramètres manquants (from, to, player_id)'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        # Récupérer le joueur
        try:
            player = Player.objects.get(id=player_id, game=game)
        except Player.DoesNotExist:
            return Response({
                'error': 'Joueur introuvable dans cette partie'
            }, status=status.HTTP_404_NOT_FOUND)
        
        # Vérifier que c'est bien le tour du joueur
        if player.color != game.current_turn:
            return Response({
                'error': f"Ce n'est pas votre tour ! C'est au tour des {game.current_turn}s"
            }, status=status.HTTP_403_FORBIDDEN)
        
        # Valider le coup avec python-chess
        try:
            board = chess.Board(game.fen)
        except ValueError:
            return Response({
                'error': 'État de partie invalide (FEN corrompu)'
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        
        try:
            # Construire le coup UCI
            uci_move = f"{from_square}{to_square}"
            if promotion and promotion != 'q':
                uci_move += promotion
            
            move = chess.Move.from_uci(uci_move)
            
            # Vérifier si le coup est légal
            if move not in board.legal_moves:
                return Response({
                    'error': 'Coup illégal',
                    'legal_moves': [m.uci() for m in board.legal_moves]
                }, status=status.HTTP_400_BAD_REQUEST)
            
            
            board.push(move)
            
            # 🔥 CORRECTION: Calculer le numéro du coup
            move_count = game.moves.count() + 1
            
            # Enregistrer le coup dans la base de données
            Move.objects.create(
                game=game,
                player=player,
                from_square=from_square,
                to_square=to_square,
                promotion=promotion if promotion != 'q' else None,
                fen_after=board.fen(),
                move_number=move_count  # ✅ AJOUTÉ
            )
            
            # Mettre à jour l'état de la partie
            game.fen = board.fen()
            game.current_turn = 'black' if game.current_turn == 'white' else 'white'
            game.move_count = board.fullmove_number
            
            # Vérifier la fin de partie
            if board.is_checkmate():
                game.status = 'finished'
                game.winner = 'white' if board.turn == chess.BLACK else 'black'
            elif board.is_stalemate():
                game.status = 'finished'
                game.winner = 'draw'
            elif board.is_insufficient_material():
                game.status = 'finished'
                game.winner = 'draw'
            elif board.is_fifty_moves():
                game.status = 'finished'
                game.winner = 'draw'
            elif board.is_repetition():
                game.status = 'finished'
                game.winner = 'draw'
            
            game.save()
            
            return Response({
                'success': True,
                'fen': game.fen,
                'current_turn': game.current_turn,
                'status': game.status,
                'winner': game.winner,
                'move_count': game.move_count,
                'is_check': board.is_check(),
                'is_checkmate': board.is_checkmate(),
                'is_stalemate': board.is_stalemate(),
                'move': {
                    'from': from_square,
                    'to': to_square,
                    'promotion': promotion,
                    'uci': move.uci()
                }
            }, status=status.HTTP_200_OK)
            
        except ValueError as e:
            return Response({
                'error': f'Format de coup invalide: {str(e)}'
            }, status=status.HTTP_400_BAD_REQUEST)
            
    except Game.DoesNotExist:
        return Response({
            'error': 'Partie introuvable'
        }, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        return Response({
            'error': f'Erreur serveur: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['GET'])
def game_state(request, game_id):
    """Retourner l'état complet du jeu"""
    try:
        game = Game.objects.get(id=game_id)
        players = game.players.all()
        
        # 🆕 RÉCUPÉRER LES PROFILS À JOUR
        white_player = players.filter(color='white').first()
        black_player = players.filter(color='black').first()
        
        # Construire les données des joueurs
        white_data = None
        black_data = None
        
        if white_player:
            # 🆕 RÉCUPÉRER LE PROFIL ACTUEL (pas le username du Player)
            profile = PlayerProfile.objects.filter(username=white_player.username).first()
            if not profile:
                # Si pas de profil, chercher par l'ancien username via le Player.profile
                profile = white_player.profile
            
            white_data = {
                'username': profile.username if profile else white_player.username,
                'color': 'white',
                'connected': white_player.connected,
                'avatar_color': profile.avatar_color if profile else '#6A11CB',
                'avatar_initials': profile.avatar_initials if profile else white_player.username[:2].upper(),
                'avatar_url': profile.avatar_url if profile else None,
                'rating': profile.rating if profile else 1200,
            }
        
        if black_player:
            # 🆕 RÉCUPÉRER LE PROFIL ACTUEL
            profile = PlayerProfile.objects.filter(username=black_player.username).first()
            if not profile:
                profile = black_player.profile
            
            black_data = {
                'username': profile.username if profile else black_player.username,
                'color': 'black',
                'connected': black_player.connected,
                'avatar_color': profile.avatar_color if profile else '#6A11CB',
                'avatar_initials': profile.avatar_initials if profile else black_player.username[:2].upper(),
                'avatar_url': profile.avatar_url if profile else None,
                'rating': profile.rating if profile else 1200,
            }
        
        # Récupérer les messages de chat
        chat_messages = game.chat_messages.all().order_by('timestamp')
        messages_data = [msg.to_dict() for msg in chat_messages]
        
        # Récupérer les coups
        moves = game.moves.all().order_by('move_number')
        moves_data = []
        for move in moves:
            moves_data.append({
                'from': move.from_square,
                'to': move.to_square,
                'promotion': move.promotion,
                'move_number': move.move_number,
            })
        
        response_data = {
            'id': game.id,
            'status': game.status,
            'fen': game.fen,
            'current_turn': game.current_turn,
            'winner': game.winner,
            'white_player': white_data,
            'black_player': black_data,
            'players_count': players.count(),
            'moves': moves_data,
            'chat_messages': messages_data,
            'created_at': game.created_at.isoformat(),
            'updated_at': game.updated_at.isoformat(),
        }
        
        print(f"📊 État du jeu #{game_id}:")
        print(f"   - Blanc: {white_data['username'] if white_data else 'Aucun'}")
        print(f"   - Noir: {black_data['username'] if black_data else 'Aucun'}")
        print(f"   - Status: {game.status}")
        
        return Response(response_data, status=status.HTTP_200_OK)
        
    except Game.DoesNotExist:
        return Response(
            {'error': 'Partie non trouvée'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Erreur game_state: {e}")
        import traceback
        print(traceback.format_exc())
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def get_game_state(request, game_id):
    """Alias pour game_state - pour compatibilité"""
    return game_state(request, game_id)


@api_view(['GET'])
def list_games(request):
    """Lister toutes les parties disponibles"""
    try:
        # Filtrer par statut si spécifié
        game_status = request.query_params.get('status')
        
        if game_status:
            games = Game.objects.filter(status=game_status)
        else:
            games = Game.objects.all()
        
        games = games.order_by('-created_at')[:20]  # Limiter à 20 parties
        
        games_data = []
        for game in games:
            players_count = game.players.count()
            
            games_data.append({
                'id': game.id,
                'status': game.status,
                'players_count': players_count,
                'current_turn': game.current_turn,
                'winner': game.winner,
                'time_per_player': game.time_per_player,
                'created_at': game.created_at.isoformat(),
            })
        
        return Response({
            'games': games_data,
            'count': len(games_data)
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        return Response({
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


# ══════════════════════════════════════════════════════════════════
# VUES DE PROFIL ET AVATAR
# ══════════════════════════════════════════════════════════════════

@api_view(['GET'])
def get_profile(request, username):
    """
    Récupérer le profil d'un joueur
    GET /api/profiles/<username>/
    """
    try:
        print(f"\n📡 [GET_PROFILE] Chargement profil pour: {username}")
        
        # Chercher le profil
        profile = PlayerProfile.objects.filter(username=username).first()
        
        if profile:
            print(f"✅ [GET_PROFILE] Profil trouvé: {username}")
            
            avatar_url = profile.avatar_url
            print(f"📸 [GET_PROFILE] Avatar URL: {avatar_url}")
            
            return Response({
                'id': profile.id,
                'username': profile.username,
                'bio': profile.bio,
                'avatar_color': profile.avatar_color,
                'avatar_initials': profile.avatar_initials,
                'avatar_url': avatar_url,
                'games_played': profile.games_played,
                'wins': profile.wins,
                'losses': profile.losses,
                'rating': profile.rating,
                'created_at': profile.created_at.isoformat(),
            }, status=status.HTTP_200_OK)
        else:
            print(f"⚠️ [GET_PROFILE] Profil non trouvé: {username}")
            return Response({
                'error': 'Profil non trouvé'
            }, status=status.HTTP_404_NOT_FOUND)
            
    except Exception as e:
        print(f"❌ [GET_PROFILE] Erreur: {e}")
        import traceback
        traceback.print_exc()
        return Response({
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['POST'])
def create_profile(request):
    """
    Créer un nouveau profil de joueur (ou retourner l'existant)
    POST /api/profiles/create/
    """
    try:
        username = request.data.get('username')
        bio = request.data.get('bio', 'Nouveau joueur d\'échecs')
        avatar_color = request.data.get('avatar_color')
        
        if not username:
            return Response(
                {'error': 'Le nom d\'utilisateur est requis'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"\n{'='*60}")
        print(f"🆕 [CREATE_PROFILE] Username: {username}")
        print(f"{'='*60}")
        
        # ✅ VÉRIFIER SI LE PROFIL EXISTE DÉJÀ
        existing_profile = PlayerProfile.objects.filter(username=username).first()
        
        if existing_profile:
            print(f"✅ [CREATE_PROFILE] Profil existant trouvé: ID={existing_profile.id}")
            print(f"   Retour du profil existant au lieu d'en créer un nouveau")
            
            avatar_url = None
            if existing_profile.avatar_image:
                avatar_url = request.build_absolute_uri(existing_profile.avatar_image.url)
            
            response_data = {
                'success': True,
                'message': 'Profil existant récupéré',
                'profile': {
                    'id': existing_profile.id,
                    'username': existing_profile.username,
                    'avatar_color': existing_profile.avatar_color,
                    'avatar_initials': existing_profile.avatar_initials,
                    'avatar_url': avatar_url,
                    'bio': existing_profile.bio,
                    'rating': existing_profile.rating,
                    'games_played': existing_profile.games_played,
                    'wins': existing_profile.wins,
                    'losses': existing_profile.losses,
                    'created_at': existing_profile.created_at.isoformat(),
                }
            }
            print(f"✅ [CREATE_PROFILE] Réponse envoyée avec profil existant")
            print(f"{'='*60}\n")
            return Response(response_data, status=status.HTTP_200_OK)
        
        # Créer un nouveau profil seulement s'il n'existe pas
        print(f"🆕 [CREATE_PROFILE] Aucun profil existant, création d'un nouveau...")
        
        # Générer une couleur d'avatar si non fournie
        if not avatar_color:
            colors = ['#6A11CB', '#2575FC', '#FF512F', '#F09819', '#7F00FF', '#00B4DB', '#FF416C', '#FF4B2B']
            avatar_color = random.choice(colors)
        
        # Créer les initiales à partir du username
        avatar_initials = username[:2].upper()
        
        # Créer le profil
        profile = PlayerProfile.objects.create(
            username=username,
            avatar_color=avatar_color,
            avatar_initials=avatar_initials,
            bio=bio,
            rating=1200  # Classement initial
        )
        
        print(f"✅ [CREATE_PROFILE] Nouveau profil créé: ID={profile.id}")
        print(f"   Username: {profile.username}")
        print(f"   Couleur: {profile.avatar_color}")
        print(f"{'='*60}\n")
        
        return Response({
            'success': True,
            'message': 'Profil créé avec succès',
            'profile': {
                'id': profile.id,
                'username': profile.username,
                'avatar_color': profile.avatar_color,
                'avatar_initials': profile.avatar_initials,
                'bio': profile.bio,
                'rating': profile.rating,
                'created_at': profile.created_at.isoformat(),
            }
        }, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f"❌ [CREATE_PROFILE] ERREUR: {str(e)}")
        import traceback
        print(traceback.format_exc())
        print(f"{'='*60}\n")
        return Response(
            {'error': f'Erreur lors de la création du profil: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['PUT', 'PATCH'])
def update_profile(request, username):
    """
    Mettre à jour le profil d'un joueur
    PUT/PATCH /api/profiles/<username>/
    """
    try:
        print(f"\n{'='*60}")
        print(f"📝 [UPDATE_PROFILE]")
        print(f"{'='*60}")
        print(f"👤 Username URL: {username}")
        print(f"📥 Request data: {request.data}")
        
        # Chercher le profil
        try:
            profile = PlayerProfile.objects.get(username=username)
            print(f"✅ Profil trouvé: ID={profile.id}, Username={profile.username}")
        except PlayerProfile.DoesNotExist:
            print(f"❌ Profil non trouvé pour username: {username}")
            return Response(
                {'error': f'Profil introuvable pour {username}'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Sauvegarder l'ancien username pour les logs
        old_username = profile.username
        
        # Mettre à jour le username si fourni
        if 'username' in request.data:
            new_username = request.data['username'].strip()
            print(f"🔄 Changement username: {old_username} → {new_username}")
            
            if new_username and new_username != profile.username:
                # Vérifier si le nouveau username existe déjà
                if PlayerProfile.objects.filter(username=new_username).exclude(id=profile.id).exists():
                    print(f"❌ Username {new_username} déjà pris")
                    return Response(
                        {'error': 'Ce nom d\'utilisateur existe déjà'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
                
                # 🆕 SYNCHRONISER AVEC LES PARTIES EN COURS via le modèle Player
                from .models import Player
                
                # Mettre à jour tous les Player avec cet username
                players_updated = Player.objects.filter(username=old_username).update(
                    username=new_username
                )
                
                if players_updated > 0:
                    print(f"🔄 {players_updated} Player(s) mis à jour avec le nouveau username")
                
                # Mettre à jour le profil
                profile.username = new_username
                profile.avatar_initials = new_username[:2].upper()
                print(f"✅ Username mis à jour: {profile.username}")
        
        # Mettre à jour la bio
        if 'bio' in request.data:
            bio = request.data['bio']
            print(f"📝 Bio: {bio[:50]}..." if len(bio) > 50 else f"📝 Bio: {bio}")
            
            if len(bio) > 200:
                print(f"❌ Bio trop longue: {len(bio)} caractères")
                return Response(
                    {'error': 'Bio trop longue (max 200 caractères)'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            profile.bio = bio
        
        # Mettre à jour la couleur
        if 'avatar_color' in request.data:
            profile.avatar_color = request.data['avatar_color']
            print(f"🎨 Couleur: {profile.avatar_color}")
# Mettre à jour l'avatar URL (ImgBB)
if 'avatar_url' in request.data:
    avatar_url = request.data['avatar_url']
    print(f"📸 Avatar URL: {avatar_url}")
    profile.avatar_url = avatar_url
        
        # Sauvegarder
        profile.save()
        print(f"💾 Profil sauvegardé avec succès")
        
        # Construire la réponse
        avatar_url = None
        if profile.avatar_image:
            avatar_url = request.build_absolute_uri(profile.avatar_image.url)
        
        response_data = {
            'success': True,
            'message': 'Profil mis à jour avec succès',
            'profile': {
                'id': profile.id,
                'username': profile.username,
                'bio': profile.bio,
                'avatar_color': profile.avatar_color,
                'avatar_initials': profile.avatar_initials,
                'avatar_url': avatar_url,
                'rating': profile.rating,
                'games_played': profile.games_played,
                'wins': profile.wins,
                'losses': profile.losses,
            }
        }
        
        print(f"✅ Réponse envoyée:")
        print(f"   Username: {profile.username}")
        print(f"   Bio: {profile.bio}")
        print(f"{'='*60}\n")
        
        return Response(response_data, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"❌ [UPDATE_PROFILE] ERREUR: {str(e)}")
        import traceback
        print(traceback.format_exc())
        print(f"{'='*60}\n")
        return Response(
            {'error': f'Erreur serveur: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
def list_profiles(request):
    """Lister tous les profils"""
    try:
        profiles = PlayerProfile.objects.all().order_by('-rating')[:50]
        
        profiles_data = []
        for profile in profiles:
            avatar_url = None
            if profile.avatar_image:
                avatar_url = request.build_absolute_uri(profile.avatar_image.url)
            
            profiles_data.append({
                'username': profile.username,
                'avatar_color': profile.avatar_color,
                'avatar_initials': profile.avatar_initials,
                'avatar_url': avatar_url,
                'rating': profile.rating,
                'games_played': profile.games_played,
                'wins': profile.wins,
                'losses': profile.losses,
            })
        
        return Response({
            'profiles': profiles_data,
            'count': len(profiles_data)
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['POST'])
def upload_avatar(request, username):
    """Upload d'une image d'avatar vers ImgBB"""
    try:
        print(f"\n{'='*60}")
        print(f"📤 [UPLOAD_AVATAR] Début upload pour: {username}")
        print(f"{'='*60}")
        
        avatar_file = request.FILES.get('avatar')
        
        if not avatar_file:
            print("❌ Aucun fichier reçu")
            return Response({'error': 'Image requise'}, status=status.HTTP_400_BAD_REQUEST)
        
        print(f"📁 Fichier reçu: {avatar_file.name}")
        print(f"📏 Taille: {avatar_file.size / 1024:.2f} KB")
        print(f"🎨 Type: {avatar_file.content_type}")
        
        # Vérifier le type de fichier
        allowed_types = ['image/jpeg', 'image/png', 'image/gif', 'image/webp']
        if avatar_file.content_type not in allowed_types:
            print(f"❌ Type non supporté: {avatar_file.content_type}")
            return Response(
                {'error': 'Format non supporté. Utilisez JPEG, PNG, GIF ou WebP'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Vérifier la taille (max 5MB)
        if avatar_file.size > 5 * 1024 * 1024:
            print(f"❌ Fichier trop grand: {avatar_file.size / (1024*1024):.2f} MB")
            return Response(
                {'error': 'Image trop grande. Maximum 5MB'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Valider que c'est vraiment une image
        try:
            img = Image.open(avatar_file)
            img.verify()
            avatar_file.seek(0)  # Reset après verify
            print("✅ Image valide")
        except Exception as e:
            print(f"❌ Image invalide: {e}")
            return Response(
                {'error': 'Fichier image invalide'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # 🔥 UPLOAD VERS IMGBB
        print("📤 Upload vers ImgBB...")
        
        api_key = settings.IMGBB_API_KEY
        
        if not api_key:
            print("❌ Clé API ImgBB manquante!")
            return Response(
                {'error': 'Configuration serveur incorrecte (IMGBB_API_KEY manquante)'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        
        print(f"🔑 Clé API: {api_key[:10]}...")
        
        # Encoder l'image en base64
        avatar_file.seek(0)
        image_data = base64.b64encode(avatar_file.read()).decode('utf-8')
        print(f"✅ Image encodée en base64: {len(image_data)} caractères")
        
        # Préparer la requête ImgBB
        url = 'https://api.imgbb.com/1/upload'
        payload = {
            'key': api_key,
            'image': image_data,
            'name': f"{username}_avatar"
        }
        
        print("🌐 Envoi vers ImgBB...")
        response = requests.post(url, data=payload, timeout=30)
        
        print(f"📊 Réponse ImgBB: Status {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            
            if data.get('success'):
                imgbb_url = data['data']['url']
                print(f"✅ Upload réussi!")
                print(f"🔗 URL ImgBB: {imgbb_url}")
                
                # Récupérer ou créer le profil
                profile, created = PlayerProfile.objects.get_or_create(username=username)
                
                if created:
                    print(f"🆕 Nouveau profil créé pour {username}")
                else:
                    print(f"✅ Profil existant trouvé pour {username}")
                
                # ✅ SAUVEGARDER L'URL IMGBB (pas le fichier local!)
                profile.avatar_url = imgbb_url
                profile.save()
                
                print(f"💾 Avatar URL sauvegardé dans le profil")
                print(f"{'='*60}\n")
                
                return Response({
                    'success': True,
                    'message': 'Avatar uploadé avec succès',
                    'avatar_url': imgbb_url,
                    'username': profile.username,
                    'avatar_color': profile.avatar_color,
                    'avatar_initials': profile.avatar_initials,
                }, status=status.HTTP_200_OK)
            else:
                error_msg = data.get('error', {}).get('message', 'Erreur inconnue')
                print(f"❌ ImgBB erreur: {error_msg}")
                print(f"{'='*60}\n")
                return Response(
                    {'error': f'Erreur ImgBB: {error_msg}'},
                    status=status.HTTP_500_INTERNAL_SERVER_ERROR
                )
        else:
            error_data = response.text
            print(f"❌ Erreur HTTP {response.status_code}")
            print(f"📄 Réponse: {error_data[:200]}")
            print(f"{'='*60}\n")
            return Response(
                {'error': f'Erreur serveur ImgBB (Status {response.status_code})'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        
    except PlayerProfile.DoesNotExist:
        print(f"❌ Profil introuvable: {username}")
        print(f"{'='*60}\n")
        return Response({'error': 'Profil introuvable'}, status=status.HTTP_404_NOT_FOUND)
    except requests.Timeout:
        print("❌ Timeout lors de l'upload vers ImgBB")
        print(f"{'='*60}\n")
        return Response(
            {'error': 'Timeout lors de l\'upload. Réessayez.'},
            status=status.HTTP_504_GATEWAY_TIMEOUT
        )
    except Exception as e:
        print(f"❌ Erreur inattendue: {e}")
        import traceback
        print(traceback.format_exc())
        print(f"{'='*60}\n")
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
@api_view(['DELETE'])
def delete_avatar(request, username):
    """Supprimer l'avatar d'un joueur"""
    try:
        profile = PlayerProfile.objects.get(username=username)
        
        if profile.avatar_image:
            # Supprimer le fichier physique
            if os.path.isfile(profile.avatar_image.path):
                os.remove(profile.avatar_image.path)
            
            profile.avatar_image = None
            profile.save()
            
            return Response({
                'success': True,
                'message': 'Avatar supprimé avec succès',
            }, status=status.HTTP_200_OK)
        else:
            return Response(
                {'error': 'Aucun avatar à supprimer'},
                status=status.HTTP_404_NOT_FOUND
            )
        
    except PlayerProfile.DoesNotExist:
        return Response({'error': 'Profil introuvable'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


# ══════════════════════════════════════════════════════════════════
# VUES DE CHAT
# ══════════════════════════════════════════════════════════════════

@api_view(['GET'])
def chat_messages(request, game_id):
    """Récupérer les messages d'une partie"""
    try:
        game = Game.objects.get(id=game_id)
        messages = ChatMessage.objects.filter(game=game).order_by('-timestamp')[:50]
        
        messages_data = []
        for msg in messages:
            messages_data.append({
                'id': msg.id,
                'player_id': msg.player.id,
                'player_username': msg.player.username,
                'content': msg.content,
                'timestamp': msg.timestamp.isoformat(),
            })
        
        return Response({
            'messages': reversed(messages_data),  # Plus ancien en premier
            'count': len(messages_data)
        }, status=status.HTTP_200_OK)
        
    except Game.DoesNotExist:
        return Response({'error': 'Partie introuvable'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['POST'])
def send_chat_message(request, game_id):
    """Envoyer un message dans le chat de la partie"""
    try:
        game = Game.objects.get(id=game_id)
        
        # Récupérer le username depuis la requête
        username = request.data.get('username')
        message_text = request.data.get('message', '')
        
        if not username or not message_text:
            return Response(
                {'error': 'Username et message requis'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        print(f"💬 Nouveau message:")
        print(f"   De: {username}")
        print(f"   Message: {message_text[:50]}")
        
        # Trouver le joueur dans cette partie
        player = game.players.filter(username=username).first()
        
        if not player:
            # Si pas trouvé, c'est peut-être que le username a changé
            # Chercher par profil
            profile = PlayerProfile.objects.filter(username=username).first()
            if profile:
                # Mettre à jour le Player avec le nouveau username
                player = game.players.filter(profile=profile).first()
                if player and player.username != username:
                    print(f"🔄 Mise à jour username du Player: {player.username} → {username}")
                    player.username = username
                    player.save()
        
        if not player:
            return Response(
                {'error': 'Joueur non trouvé dans cette partie'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # 🆕 CRÉER LE MESSAGE AVEC LE BON CHAMP
        chat_message = ChatMessage.objects.create(
            game=game,
            player=player,
            message=message_text,  # ✅ C'est "message" pas "content"
            is_system=False
        )
        
        print(f"✅ Message sauvegardé: ID={chat_message.id}")
        
        return Response(
            {
                'success': True,
                'message': chat_message.to_dict()
            },
            status=status.HTTP_201_CREATED
        )
        
    except Game.DoesNotExist:
        return Response(
            {'error': 'Partie non trouvée'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f"❌ Erreur send_chat_message: {e}")
        import traceback
        print(traceback.format_exc())
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
