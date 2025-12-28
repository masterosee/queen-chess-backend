# game/serializers.py
from rest_framework import serializers
from .models import PlayerProfile, Game, Player, Move, ChatMessage


class PlayerProfileSerializer(serializers.ModelSerializer):
    """Serializer pour le profil joueur avec avatar"""
    avatar_url = serializers.SerializerMethodField()
    win_rate = serializers.SerializerMethodField()
    
    class Meta:
        model = PlayerProfile
        fields = [
            'id', 'username', 'avatar_color', 'avatar_initials', 
            'avatar_url', 'bio', 'games_played', 'wins', 
            'losses', 'rating', 'win_rate', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at', 'avatar_initials']
    
    def get_avatar_url(self, obj):
        """Retourner l'URL complète de l'avatar"""
        if obj.avatar_image:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.avatar_image.url)
            # Fallback si pas de request dans le contexte
            return obj.avatar_image.url
        return None
    
    def get_win_rate(self, obj):
        """Calculer le taux de victoire"""
        if obj.games_played > 0:
            return round((obj.wins / obj.games_played) * 100, 1)
        return 0.0


class PlayerSerializer(serializers.ModelSerializer):
    """Serializer pour un joueur dans une partie"""
    profile = PlayerProfileSerializer(read_only=True)
    avatar_url = serializers.SerializerMethodField()
    avatar_color = serializers.SerializerMethodField()
    avatar_initials = serializers.SerializerMethodField()
    
    class Meta:
        model = Player
        fields = [
            'id', 'username', 'color', 'connected', 'joined_at',
            'profile', 'avatar_url', 'avatar_color', 'avatar_initials'
        ]
        read_only_fields = ['id', 'joined_at']
    
    def get_avatar_url(self, obj):
        """Retourner l'URL de l'avatar du profil"""
        if obj.profile and obj.profile.avatar_image:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.profile.avatar_image.url)
            return obj.profile.avatar_image.url
        return None
    
    def get_avatar_color(self, obj):
        """Retourner la couleur d'avatar du profil"""
        if obj.profile:
            return obj.profile.avatar_color
        return '#6A11CB'
    
    def get_avatar_initials(self, obj):
        """Retourner les initiales du profil"""
        if obj.profile:
            return obj.profile.avatar_initials
        return obj.username[:2].upper() if len(obj.username) >= 2 else obj.username[0].upper()


class MoveSerializer(serializers.ModelSerializer):
    """Serializer pour un coup d'échecs"""
    player_username = serializers.CharField(source='player.username', read_only=True)
    player_color = serializers.CharField(source='player.color', read_only=True)
    
    class Meta:
        model = Move
        fields = [
            'id', 'from_square', 'to_square', 'promotion', 
            'fen_after', 'move_number', 'timestamp',
            'player_username', 'player_color'
        ]
        read_only_fields = ['id', 'timestamp', 'move_number', 'fen_after']


class ChatMessageSerializer(serializers.ModelSerializer):
    """Serializer pour les messages de chat"""
    player_username = serializers.CharField(source='player.username', read_only=True)
    player_id = serializers.IntegerField(source='player.id', read_only=True)
    avatar_color = serializers.SerializerMethodField()
    avatar_initials = serializers.SerializerMethodField()
    avatar_url = serializers.SerializerMethodField()
    
    class Meta:
        model = ChatMessage
        fields = [
            'id', 'player_id', 'player_username', 'message', 
            'timestamp', 'is_system', 'avatar_color', 
            'avatar_initials', 'avatar_url'
        ]
        read_only_fields = ['id', 'timestamp', 'player_id', 'player_username']
    
    def get_avatar_color(self, obj):
        """Retourner la couleur d'avatar du joueur"""
        if obj.player.profile:
            return obj.player.profile.avatar_color
        return '#6A11CB'
    
    def get_avatar_initials(self, obj):
        """Retourner les initiales du joueur"""
        if obj.player.profile:
            return obj.player.profile.avatar_initials
        return obj.player.username[:2].upper()
    
    def get_avatar_url(self, obj):
        """Retourner l'URL de l'avatar du joueur"""
        if obj.player.profile and obj.player.profile.avatar_image:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.player.profile.avatar_image.url)
            return obj.player.profile.avatar_image.url
        return None


class GameSerializer(serializers.ModelSerializer):
    """Serializer pour une partie d'échecs"""
    players = PlayerSerializer(many=True, read_only=True)
    moves = MoveSerializer(many=True, read_only=True)
    moves_count = serializers.SerializerMethodField()
    
    # 🔥 AJOUT: Informations des joueurs blanc et noir
    white_player = serializers.SerializerMethodField()
    black_player = serializers.SerializerMethodField()
    players_count = serializers.SerializerMethodField()
    
    class Meta:
        model = Game
        fields = [
            'id', 'status', 'fen', 'current_turn', 'winner',
            'time_per_player', 'created_at', 'updated_at',
            'players', 'moves', 'moves_count',
            'white_player', 'black_player', 'players_count'  # 🔥 AJOUTÉ
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']
    
    def get_moves_count(self, obj):
        """Retourner le nombre de coups joués"""
        return obj.moves.count()
    
    def get_players_count(self, obj):
        """Retourner le nombre de joueurs"""
        return obj.players.count()
    
    def get_white_player(self, obj):
        """Retourner les infos du joueur blanc"""
        white = obj.players.filter(color='white').first()
        if white:
            return {
                'username': white.username,
                'avatar_color': white.profile.avatar_color if white.profile else '#6A11CB',
                'avatar_initials': white.profile.avatar_initials if white.profile else white.username[:2].upper(),
                'avatar_url': self._get_full_avatar_url(white),
            }
        return None
    
    def get_black_player(self, obj):
        """Retourner les infos du joueur noir"""
        black = obj.players.filter(color='black').first()
        if black:
            return {
                'username': black.username,
                'avatar_color': black.profile.avatar_color if black.profile else '#FF6B6B',
                'avatar_initials': black.profile.avatar_initials if black.profile else black.username[:2].upper(),
                'avatar_url': self._get_full_avatar_url(black),
            }
        return None
    
    def _get_full_avatar_url(self, player):
        """Retourner l'URL complète de l'avatar d'un joueur"""
        if player.profile and player.profile.avatar_image:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(player.profile.avatar_image.url)
            return player.profile.avatar_image.url
        return None


class GameListSerializer(serializers.ModelSerializer):
    """Serializer simplifié pour la liste des parties"""
    players_count = serializers.SerializerMethodField()
    white_player = serializers.SerializerMethodField()
    black_player = serializers.SerializerMethodField()
    
    class Meta:
        model = Game
        fields = [
            'id', 'status', 'current_turn', 'winner',
            'time_per_player', 'created_at', 'players_count',
            'white_player', 'black_player'
        ]
    
    def get_players_count(self, obj):
        return obj.players.count()
    
    def get_white_player(self, obj):
        white = obj.players.filter(color='white').first()
        if white:
            return {
                'username': white.username,
                'avatar_color': white.profile.avatar_color if white.profile else '#6A11CB',
                'avatar_initials': white.profile.avatar_initials if white.profile else white.username[:2].upper(),
            }
        return None
    
    def get_black_player(self, obj):
        black = obj.players.filter(color='black').first()
        if black:
            return {
                'username': black.username,
                'avatar_color': black.profile.avatar_color if black.profile else '#FF6B6B',
                'avatar_initials': black.profile.avatar_initials if black.profile else black.username[:2].upper(),
            }
        return None


class AvatarUploadSerializer(serializers.Serializer):
    """Serializer pour l'upload d'avatar"""
    avatar = serializers.ImageField(required=True)
    
    def validate_avatar(self, value):
        """Valider l'image d'avatar"""
        # Vérifier la taille (max 5MB)
        if value.size > 5 * 1024 * 1024:
            raise serializers.ValidationError("L'image ne doit pas dépasser 5MB")
        
        # Vérifier le format
        allowed_types = ['image/jpeg', 'image/png', 'image/gif', 'image/webp']
        if value.content_type not in allowed_types:
            raise serializers.ValidationError(
                "Format non supporté. Utilisez JPEG, PNG, GIF ou WebP"
            )
        
        return value