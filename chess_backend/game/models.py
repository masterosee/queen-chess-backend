# game/models.py
from django.db import models
from django.utils import timezone
from PIL import Image
import json
import random
import os

class Game(models.Model):
    STATUS_CHOICES = [
        ('waiting', 'En attente'),
        ('playing', 'En cours'),
        ('finished', 'Terminée'),
    ]
    
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='waiting')
    fen = models.TextField(default='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1')
    current_turn = models.CharField(max_length=5, default='white')
    winner = models.CharField(max_length=10, null=True, blank=True)
    time_per_player = models.IntegerField(null=True, blank=True, help_text="Minutes par joueur")
    
    def __str__(self):
        return f"Game #{self.id} - {self.status}"
    
    def add_player(self, username):
        """Ajouter un joueur avec assignation automatique de couleur"""
        existing_players = self.players.all()
        
        if existing_players.count() >= 2:
            raise ValueError("Cette partie est déjà complète")
        
        if existing_players.filter(username=username).exists():
            raise ValueError(f"Le joueur {username} est déjà dans cette partie")
        
        if not existing_players.exists():
            color = 'white'
        else:
            existing_colors = list(existing_players.values_list('color', flat=True))
            if 'white' not in existing_colors:
                color = 'white'
            elif 'black' not in existing_colors:
                color = 'black'
            else:
                raise ValueError("Les deux couleurs sont déjà assignées")
        
        player = Player.objects.create(
            game=self,
            username=username,
            color=color
        )
        
        if self.players.count() == 2:
            self.status = 'playing'
            self.save()
            
        return player
    
    class Meta:
        ordering = ['-created_at']

class PlayerProfile(models.Model):
    username = models.CharField(max_length=100, unique=True, db_index=True)
    avatar_color = models.CharField(max_length=7, default='#6A11CB')
    avatar_initials = models.CharField(max_length=2, blank=True)
    avatar_image = models.ImageField(upload_to='avatars/', null=True, blank=True)
    avatar_url = models.URLField(max_length=500, blank=True, null=True, help_text="URL de l'avatar hébergé sur ImgBB")
    bio = models.TextField(max_length=200, blank=True)
    games_played = models.IntegerField(default=0)
    wins = models.IntegerField(default=0)
    losses = models.IntegerField(default=0)
    rating = models.IntegerField(default=1200)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    def save(self, *args, **kwargs):
        if not self.avatar_initials and self.username:
            words = self.username.split()
            if len(words) >= 2:
                self.avatar_initials = (words[0][0] + words[1][0]).upper()
            else:
                self.avatar_initials = self.username[:2].upper() if len(self.username) >= 2 else self.username[0].upper()
        
        if not self.avatar_color or self.avatar_color == '#6A11CB':
            colors = ['#6A11CB', '#FF6B6B', '#4ECDC4', '#FFD93D', '#95E1D3', '#F38181', '#AA96DA', '#FCBAD3', '#A8D8EA', '#FFAAA7']
            self.avatar_color = random.choice(colors)
        
        super().save(*args, **kwargs)
        
        if self.avatar_image:
            self._resize_avatar()
    
    def _resize_avatar(self):
        try:
            img = Image.open(self.avatar_image.path)
            if img.mode in ('RGBA', 'LA', 'P'):
                img = img.convert('RGB')
            if img.height > 512 or img.width > 512:
                output_size = (512, 512)
                img.thumbnail(output_size, Image.Resampling.LANCZOS)
                img.save(self.avatar_image.path, quality=85, optimize=True)
        except Exception as e:
            print(f"Erreur redimensionnement avatar: {e}")
    
    def delete_avatar(self):
        if self.avatar_image:
            if os.path.isfile(self.avatar_image.path):
                os.remove(self.avatar_image.path)
            self.avatar_image = None
            self.save()
    
    # 🔥 NOUVELLE MÉTHODE - TOUJOURS RETOURNER UN AVATAR
    def get_avatar_url(self):
        """Retourne l'avatar uploadé ou génère un avatar par défaut"""
        # Si l'utilisateur a uploadé un avatar
        if self.avatar_url:
            # Forcer HTTPS
            url = self.avatar_url
            if url.startswith('http://'):
                url = url.replace('http://', 'https://', 1)
            return url
        
        # Sinon, générer un avatar par défaut avec UI Avatars
        # Utilise le nom et la couleur du profil
        return f"https://ui-avatars.com/api/?name={self.username}&background={self.avatar_color.replace('#', '')}&color=fff&size=200&bold=true"
    
    def to_dict(self):
        return {
            'id': self.id,
            'username': self.username,
            'avatar_color': self.avatar_color,
            'avatar_initials': self.avatar_initials,
            'avatar_url': self.get_avatar_url(),  # 🔥 UTILISE LA NOUVELLE MÉTHODE
            'bio': self.bio,
            'games_played': self.games_played,
            'wins': self.wins,
            'losses': self.losses,
            'rating': self.rating,
        }
    
    def __str__(self):
        return f"{self.username} ({self.avatar_initials})"
    
    class Meta:
        ordering = ['-created_at']

class Player(models.Model):
    COLOR_CHOICES = [
        ('white', 'Blanc'),
        ('black', 'Noir'),
    ]
    
    game = models.ForeignKey(Game, on_delete=models.CASCADE, related_name='players')
    username = models.CharField(max_length=100)
    profile = models.ForeignKey(PlayerProfile, on_delete=models.SET_NULL, null=True, blank=True, related_name='game_sessions')
    color = models.CharField(max_length=5, choices=COLOR_CHOICES)
    connected = models.BooleanField(default=True)
    joined_at = models.DateTimeField(auto_now_add=True)
    
    def save(self, *args, **kwargs):
        if self.username:
            try:
                # Chercher le profil existant PAR USERNAME
                profile = PlayerProfile.objects.get(username=self.username)
                self.profile = profile
                print(f"✅ [PLAYER.SAVE] Profil trouvé pour: {self.username}")
            except PlayerProfile.DoesNotExist:
                # Créer UNIQUEMENT si vraiment inexistant
                print(f"🆕 [PLAYER.SAVE] Création nouveau profil pour: {self.username}")
                profile = PlayerProfile.objects.create(
                    username=self.username,
                    avatar_initials=self.username[:2].upper() if len(self.username) >= 2 else self.username[0].upper()
                )
                self.profile = profile
        
        super().save(*args, **kwargs)
    
    def to_dict(self):
        profile_data = {}
        if self.profile:
            profile_data = {
                'avatar_color': self.profile.avatar_color,
                'avatar_initials': self.profile.avatar_initials,
                'avatar_url': self.profile.get_avatar_url(),  # 🔥 UTILISE LA NOUVELLE MÉTHODE
                'bio': self.profile.bio,
            }
        
        return {
            'id': self.id,
            'username': self.username,
            'color': self.color,
            'connected': self.connected,
            **profile_data,
        }
    
    def __str__(self):
        return f"{self.username} ({self.color}) - Game #{self.game.id}"
    
    class Meta:
        ordering = ['joined_at']
        unique_together = ['game', 'color']

class Move(models.Model):
    game = models.ForeignKey(Game, on_delete=models.CASCADE, related_name='moves')
    player = models.ForeignKey(Player, on_delete=models.CASCADE)
    from_square = models.CharField(max_length=2)
    to_square = models.CharField(max_length=2)
    promotion = models.CharField(max_length=1, null=True, blank=True)
    fen_after = models.TextField()
    move_number = models.IntegerField()
    timestamp = models.DateTimeField(auto_now_add=True)
    
    def __str__(self):
        return f"Move #{self.move_number}: {self.from_square}->{self.to_square}"
    
    class Meta:
        ordering = ['move_number']

class ChatMessage(models.Model):
    game = models.ForeignKey(Game, on_delete=models.CASCADE, related_name='chat_messages')
    player = models.ForeignKey(Player, on_delete=models.CASCADE, related_name='messages')
    message = models.TextField(max_length=500)
    timestamp = models.DateTimeField(auto_now_add=True)
    is_system = models.BooleanField(default=False)
    
    def __str__(self):
        return f"{self.player.username}: {self.message[:50]}"
    
    def to_dict(self):
        profile = self.player.profile
        avatar_url = None
        if profile:
            avatar_url = profile.get_avatar_url()  # 🔥 UTILISE LA NOUVELLE MÉTHODE
        
        return {
            'id': self.id,
            'player_id': self.player.id,
            'username': self.player.username,
            'avatar_color': profile.avatar_color if profile else '#6A11CB',
            'avatar_initials': profile.avatar_initials if profile else self.player.username[:2].upper(),
            'avatar_url': avatar_url,
            'message': self.message,
            'timestamp': self.timestamp.isoformat(),
            'is_system': self.is_system,
        }
    
    class Meta:
        ordering = ['timestamp']