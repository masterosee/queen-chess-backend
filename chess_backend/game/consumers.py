# chess_backend/game/consumers.py

import json
from channels.generic.websocket import AsyncWebsocketConsumer
from channels.db import database_sync_to_async
from django.core.cache import cache
from datetime import datetime


class GameConsumer(AsyncWebsocketConsumer):
    
    async def connect(self):
        self.game_id = self.scope['url_route']['kwargs']['game_id']
        self.room_group_name = f'game_{self.game_id}'
        
        # 🔥 Récupérer player_id depuis les paramètres de query
        query_string = self.scope.get('query_string', b'').decode()
        params = dict(param.split('=') for param in query_string.split('&') if '=' in param)
        self.player_id = int(params.get('player_id', 0))
        
        print(f'✅ WebSocket connecté: partie #{self.game_id}, player_id #{self.player_id}')
        
        # Rejoindre le groupe
        await self.channel_layer.group_add(
            self.room_group_name,
            self.channel_name
        )
        
        await self.accept()
        
        # ✅ CORRECTION : Marquer connecté AVANT d'envoyer l'état
        await self.mark_player_connected()
        
        # Envoyer l'état initial
        await self.send_game_state()
        
        # ✅ CORRECTION : Notifier SANS re-broadcaster
        await self.notify_player_joined_simple()
    
    async def disconnect(self, close_code):
        # Marquer le joueur comme déconnecté
        await self.mark_player_disconnected()
        
        # Quitter le groupe
        await self.channel_layer.group_discard(
            self.room_group_name,
            self.channel_name
        )
        
        print(f'🔌 WebSocket déconnecté: partie #{self.game_id}, player_id #{self.player_id}')
    
    async def receive(self, text_data):
        try:
            data = json.loads(text_data)
            message_type = data.get('type')

            if message_type == 'move':
                await self.handle_move(data)
            elif message_type == 'chat_message':
                await self.handle_chat(data)
            elif message_type == 'typing':
                await self.handle_typing(data)
            elif message_type == 'surrender':  # ✅ ABANDON
                await self.handle_surrender(data)
            elif message_type == 'request_new_game':  # ✅ NOUVELLE PARTIE
                await self.handle_new_game_request(data)
            else:
                print(f'⚠️ Type de message inconnu: {message_type}')
        except json.JSONDecodeError as e:
            print(f'❌ Erreur JSON: {e}')
        except Exception as e:
            print(f'❌ Erreur receive: {e}')
    
    # ============================================
    # ✅ GESTION DE L'ABANDON
    # ============================================
    
    async def handle_surrender(self, data):
        """Gère l'abandon d'un joueur"""
        try:
            # Enregistrer l'abandon dans la base de données
            result = await self.save_surrender()
            
            if result['success']:
                print(f'🏳️ {result["loser_username"]} a abandonné la partie #{self.game_id}')
                
                # Diffuser l'abandon à tous les joueurs
                await self.channel_layer.group_send(
                    self.room_group_name,
                    {
                        'type': 'game_surrender',
                        'loser_username': result['loser_username'],
                        'loser_color': result['loser_color'],
                        'winner_color': result['winner_color'],
                    }
                )
        except Exception as e:
            print(f'❌ Erreur handle_surrender: {e}')

    @database_sync_to_async
    def save_surrender(self):
        """Enregistre l'abandon dans la base de données"""
        from .models import Game, Player
        
        try:
            game = Game.objects.get(id=self.game_id)
            player = Player.objects.get(game_id=self.game_id, id=self.player_id)
            
            # Mettre à jour le statut de la partie
            game.status = 'finished'
            game.winner = 'black' if player.color == 'white' else 'white'
            game.save()
            
            print(f'✅ Partie #{self.game_id} terminée : {player.username} a abandonné')
            
            return {
                'success': True,
                'loser_username': player.username,
                'loser_color': player.color,
                'winner_color': 'black' if player.color == 'white' else 'white',
            }
        except Exception as e:
            print(f'❌ Erreur save_surrender: {e}')
            import traceback
            traceback.print_exc()
            return {
                'success': False,
                'error': str(e)
            }

    async def game_surrender(self, event):
        """Un joueur a abandonné"""
        print(f'🏳️ [SURRENDER] {event["loser_username"]} a abandonné')
        
        await self.send(text_data=json.dumps({
            'type': 'surrender',
            'loser_username': event['loser_username'],
            'loser_color': event['loser_color'],
            'winner_color': event['winner_color'],
        }))
    
    # ============================================
    # ✅ GESTION DE NOUVELLE PARTIE
    # ============================================
    
    async def handle_new_game_request(self, data):
        """Gère la demande de nouvelle partie"""
        try:
            result = await self.create_new_game()
            
            if result['success']:
                print(f'🎮 Nouvelle partie créée: #{result["game_id"]}')
                
                # Diffuser à tous les joueurs
                await self.channel_layer.group_send(
                    self.room_group_name,
                    {
                        'type': 'new_game_created',
                        'game_id': result['game_id'],
                        'requester_username': result['requester_username'],
                    }
                )
        except Exception as e:
            print(f'❌ Erreur handle_new_game_request: {e}')
    
    @database_sync_to_async
    def create_new_game(self):
        """Crée une nouvelle partie avec les mêmes joueurs"""
        from .models import Game, Player
        import chess
        
        try:
            # Récupérer l'ancienne partie
            old_game = Game.objects.get(id=self.game_id)
            old_players = Player.objects.filter(game=old_game)
            
            # Récupérer le joueur qui fait la demande
            requester = Player.objects.get(game_id=self.game_id, id=self.player_id)
            
            # Créer nouvelle partie
            new_game = Game.objects.create(
                fen=chess.Board().fen(),
                current_turn='white',
                status='waiting'
            )
            
            # Recréer les joueurs (inverser les couleurs)
            for old_player in old_players:
                new_color = 'black' if old_player.color == 'white' else 'white'
                Player.objects.create(
                    game=new_game,
                    username=old_player.username,
                    color=new_color,
                    profile=old_player.profile,
                    connected=False
                )
            
            print(f'✅ Nouvelle partie créée: #{new_game.id}')
            
            return {
                'success': True,
                'game_id': new_game.id,
                'requester_username': requester.username,
            }
        except Exception as e:
            print(f'❌ Erreur create_new_game: {e}')
            import traceback
            traceback.print_exc()
            return {
                'success': False,
                'error': str(e)
            }
    
    async def new_game_created(self, event):
        """Nouvelle partie créée"""
        print(f'🎮 [NEW_GAME] Partie #{event["game_id"]} créée par {event["requester_username"]}')
        
        await self.send(text_data=json.dumps({
            'type': 'new_game',
            'game_id': event['game_id'],
            'requester_username': event['requester_username'],
        }))
    
    # ============================================
    # RESTE DU CODE (inchangé)
    # ============================================
    
    @database_sync_to_async
    def get_game_data(self):
        """Récupère les données de la partie"""
        from .models import Game, Player
        
        try:
            game = Game.objects.get(id=self.game_id)
            
            # Récupérer le joueur actuel
            current_player = Player.objects.get(game=game, id=self.player_id)
            
            # Trouver l'adversaire
            opponent = Player.objects.filter(game=game).exclude(id=self.player_id).first()
            
            print(f'✅ Joueur actuel: {current_player.username} (ID: {current_player.id})')
            if opponent:
                print(f'✅ Adversaire: {opponent.username} (ID: {opponent.id})')
            else:
                print(f'⏳ Aucun adversaire pour le moment (partie #{self.game_id})')
            
            opponent_data = None
            if opponent:
                opponent_profile = opponent.profile
                opponent_data = {
                    'id': opponent.id,
                    'username': opponent.username,
                    'color': opponent.color,
                    'connected': opponent.connected,
                    'avatar_color': opponent_profile.avatar_color if opponent_profile else '#FF6B6B',
                    'avatar_initials': opponent_profile.avatar_initials if opponent_profile else opponent.username[:2].upper(),
                    'avatar_url': opponent_profile.avatar_image.url if opponent_profile and opponent_profile.avatar_image else None,
                }
            
            return {
                'fen': game.fen,
                'current_turn': game.current_turn,
                'opponent': opponent_data,
                'game_status': game.status,
            }
        except Game.DoesNotExist:
            print(f'❌ Partie #{self.game_id} non trouvée')
            return None
        except Player.DoesNotExist:
            print(f'❌ Joueur #{self.player_id} non trouvé dans la partie #{self.game_id}')
            return None
        except Exception as e:
            print(f'❌ Erreur get_game_data: {e}')
            import traceback
            traceback.print_exc()
            return None
    
    async def send_game_state(self):
        """Envoie l'état actuel du jeu"""
        game_data = await self.get_game_data()
        
        if game_data:
            await self.send(text_data=json.dumps({
                'type': 'state',
                **game_data
            }))
    
    @database_sync_to_async
    def mark_player_connected(self):
        """Marque le joueur comme connecté"""
        from .models import Player
        
        try:
            player = Player.objects.get(game_id=self.game_id, id=self.player_id)
            player.connected = True
            player.save()
            print(f'✅ Joueur #{self.player_id} marqué comme connecté')
            return True
        except Exception as e:
            print(f'❌ Erreur mark_player_connected: {e}')
            return False
    
    @database_sync_to_async
    def mark_player_disconnected(self):
        """Marque le joueur comme déconnecté"""
        from .models import Player
        
        try:
            player = Player.objects.get(game_id=self.game_id, id=self.player_id)
            player.connected = False
            player.save()
            print(f'✅ Joueur #{self.player_id} marqué comme déconnecté')
            return True
        except Exception as e:
            print(f'❌ Erreur mark_player_disconnected: {e}')
            return False
    
    @database_sync_to_async
    def get_current_player_data(self):
        """Récupère les données du joueur qui vient de se connecter"""
        from .models import Player
        
        try:
            player = Player.objects.get(game_id=self.game_id, id=self.player_id)
            player_profile = player.profile
            
            return {
                'id': player.id,
                'username': player.username,
                'color': player.color,
                'connected': player.connected,
                'avatar_color': player_profile.avatar_color if player_profile else '#6A11CB',
                'avatar_initials': player_profile.avatar_initials if player_profile else player.username[:2].upper(),
                'avatar_url': player_profile.avatar_image.url if player_profile and player_profile.avatar_image else None,
            }
        except Exception as e:
            print(f'❌ Erreur get_current_player_data: {e}')
            import traceback
            traceback.print_exc()
            return None
    
    async def notify_player_joined_simple(self):
        """
        ✅ CORRECTION : Notifie simplement les autres joueurs
        ET récupère les infos des joueurs déjà connectés
        """
        current_player_data = await self.get_current_player_data()
        
        if current_player_data:
            print(f'📢 [NOTIFY] {current_player_data["username"]} a rejoint la partie #{self.game_id}')
            
            # Envoyer notre arrivée aux AUTRES joueurs du groupe
            await self.channel_layer.group_send(
                self.room_group_name,
                {
                    'type': 'player_joined_broadcast',
                    'player': current_player_data,
                    'sender_id': self.player_id  # ✅ Ajouter l'ID de l'émetteur
                }
            )
        
        # ✅ NOUVEAU : Récupérer l'adversaire déjà connecté (si existe)
        opponent_data = await self.get_opponent_if_exists()
        if opponent_data:
            print(f'📥 [CONNECT] Adversaire déjà présent: {opponent_data["username"]}')
            # Envoyer les infos de l'adversaire à nous-même
            await self.send(text_data=json.dumps({
                'type': 'player_joined',
                'opponent': opponent_data
            }))
    
    @database_sync_to_async
    def get_opponent_if_exists(self):
        """Récupère l'adversaire s'il est déjà connecté"""
        from .models import Player
        
        try:
            opponent = Player.objects.filter(
                game_id=self.game_id,
                connected=True
            ).exclude(id=self.player_id).first()
            
            if opponent:
                opponent_profile = opponent.profile
                return {
                    'id': opponent.id,
                    'username': opponent.username,
                    'color': opponent.color,
                    'connected': opponent.connected,
                    'avatar_color': opponent_profile.avatar_color if opponent_profile else '#FF6B6B',
                    'avatar_initials': opponent_profile.avatar_initials if opponent_profile else opponent.username[:2].upper(),
                    'avatar_url': opponent_profile.avatar_image.url if opponent_profile and opponent_profile.avatar_image else None,
                }
            return None
        except Exception as e:
            print(f'❌ Erreur get_opponent_if_exists: {e}')
            return None
    
    async def handle_move(self, data):
        """Gère un coup joué"""
        try:
            from_square = data.get('from')
            to_square = data.get('to')
            promotion = data.get('promotion', 'q')
            
            # Valider et enregistrer le coup
            result = await self.validate_and_save_move(from_square, to_square, promotion)
            
            if result['success']:
                print(f'♟️ Coup validé: {from_square}→{to_square}')
                
                # Diffuser le coup à tous les joueurs (y compris nous pour confirmation)
                await self.channel_layer.group_send(
                    self.room_group_name,
                    {
                        'type': 'game_move',
                        'move': {
                            'from': from_square,
                            'to': to_square,
                            'promotion': promotion,
                            'player': result['player_username'],
                        },
                        'fen': result['fen'],
                        'current_turn': result['current_turn'],
                    }
                )
            else:
                # Envoyer l'erreur uniquement à ce joueur
                await self.send(text_data=json.dumps({
                    'type': 'error',
                    'message': result.get('error', 'Coup invalide')
                }))
        except Exception as e:
            print(f'❌ Erreur handle_move: {e}')
            await self.send(text_data=json.dumps({
                'type': 'error',
                'message': 'Erreur lors du traitement du coup'
            }))
    
    @database_sync_to_async
    def validate_and_save_move(self, from_square, to_square, promotion):
        """Valide et sauvegarde un coup"""
        from .models import Game, Player, Move
        import chess
        
        try:
            game = Game.objects.get(id=self.game_id)
            player = Player.objects.get(game_id=self.game_id, id=self.player_id)
            
            board = chess.Board(game.fen)
            
            # Créer le coup
            move = chess.Move.from_uci(f'{from_square}{to_square}{promotion if promotion != "q" else ""}')
            
            # Vérifier si le coup est légal
            if move in board.legal_moves:
                board.push(move)
                
                # ✅ CORRECTION : Calculer le numéro du coup
                move_count = Move.objects.filter(game=game).count()
                move_number = move_count + 1
                
                # Sauvegarder le coup dans l'historique
                Move.objects.create(
                    game=game,
                    player=player,
                    move_number=move_number,  # ✅ AJOUT DE CETTE LIGNE
                    from_square=from_square,
                    to_square=to_square,
                    promotion=promotion if promotion != 'q' else None,
                    fen_after=board.fen()
                )
                
                game.fen = board.fen()
                game.current_turn = 'black' if board.turn == chess.BLACK else 'white'
                
                # Vérifier l'état de la partie
                if board.is_checkmate():
                    game.status = 'finished'
                    game.winner = 'white' if board.turn == chess.BLACK else 'black'
                elif board.is_stalemate() or board.is_insufficient_material():
                    game.status = 'finished'
                    game.winner = 'draw'
                
                game.save()
                
                print(f'✅ Coup enregistré ! Nouveau tour: {game.current_turn}')
                
                return {
                    'success': True,
                    'fen': game.fen,
                    'current_turn': game.current_turn,
                    'player_username': player.username,
                }
            else:
                return {
                    'success': False,
                    'error': 'Coup illégal'
                }
        except Exception as e:
            print(f'❌ Erreur validate_and_save_move: {e}')
            import traceback
            traceback.print_exc()
            return {
                'success': False,
                'error': str(e)
            }
    
    async def handle_chat(self, data):
        """Gère un message de chat"""
        try:
            message = data.get('message', '')
            
            if not message.strip():
                return
            
            # Sauvegarder le message
            chat_data = await self.save_chat_message(message)
            
            if chat_data:
                # Diffuser à tous les joueurs
                await self.channel_layer.group_send(
                    self.room_group_name,
                    {
                        'type': 'chat_message_broadcast',
                        'message': chat_data
                    }
                )
        except Exception as e:
            print(f'❌ Erreur handle_chat: {e}')
    
    @database_sync_to_async
    def save_chat_message(self, message):
        """Sauvegarde un message de chat"""
        from .models import ChatMessage, Player
        
        try:
            player = Player.objects.get(game_id=self.game_id, id=self.player_id)
            
            chat = ChatMessage.objects.create(
                game_id=self.game_id,
                player=player,
                message=message  # ✅ CORRECTION : 'message' au lieu de 'content'
            )
            
            return {
                'id': chat.id,
                'player_id': player.id,
                'username': player.username,
                'message': chat.message,
                'timestamp': chat.timestamp.isoformat(),
            }
        except Exception as e:
            print(f'❌ Erreur save_chat_message: {e}')
            import traceback
            traceback.print_exc()
            return None
    
    async def handle_typing(self, data):
        """Gère l'indicateur de saisie"""
        try:
            is_typing = data.get('is_typing', False)
            
            # Récupérer le username du joueur
            username = await self.get_player_username()
            
            # Diffuser l'indicateur de saisie
            await self.channel_layer.group_send(
                self.room_group_name,
                {
                    'type': 'typing_indicator',
                    'player_id': self.player_id,
                    'username': username,
                    'is_typing': is_typing
                }
            )
        except Exception as e:
            print(f'❌ Erreur handle_typing: {e}')
    
    @database_sync_to_async
    def get_player_username(self):
        """Récupère le username du joueur"""
        from .models import Player
        try:
            player = Player.objects.get(game_id=self.game_id, id=self.player_id)
            return player.username
        except:
            return "Joueur"
    
    # ===========================================================
    # MÉTHODES POUR RECEVOIR LES MESSAGES DU GROUPE
    # ===========================================================
    
    async def player_joined_broadcast(self, event):
        """
        ✅ CORRECTION : Reçoit la notification qu'un joueur a rejoint
        Ignore si c'est notre propre message
        """
        sender_id = event.get('sender_id')
        
        # Si c'est nous-même qui avons envoyé, on ignore complètement
        if sender_id == self.player_id:
            return
        
        # C'est l'adversaire !
        player_data = event['player']
        print(f'📥 [BROADCAST] Adversaire détecté: {player_data["username"]}')
        
        await self.send(text_data=json.dumps({
            'type': 'player_joined',
            'opponent': player_data
        }))
    
    async def game_move(self, event):
        """Un coup a été joué"""
        print(f'📥 [MOVE] Coup reçu: {event["move"]["from"]}→{event["move"]["to"]}')
        
        await self.send(text_data=json.dumps({
            'type': 'move',
            'move': event['move'],
            'fen': event['fen'],
            'current_turn': event['current_turn'],
        }))
    
    async def chat_message_broadcast(self, event):
        """Message de chat reçu"""
        await self.send(text_data=json.dumps({
            'type': 'chat_message',
            'message': event['message']
        }))
    
    async def typing_indicator(self, event):
        """Indicateur de saisie"""
        # Ne pas renvoyer notre propre indicateur
        if event['player_id'] != self.player_id:
            await self.send(text_data=json.dumps({
                'type': 'typing',
                'player_id': event['player_id'],
                'username': event['username'],
                'is_typing': event['is_typing']
            }))
            
            