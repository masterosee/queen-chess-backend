# game/models.py
from django.db import models
from django.utils import timezone
from PIL import Image
import json
import random
import os
from datetime import timedelta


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
    # 🆕 CHOIX D'ABONNEMENT
    SUBSCRIPTION_CHOICES = [
        ('FREE', 'Gratuit'),
        ('STUDENT', 'Étudiant - Cours'),
        ('PREMIUM', 'Premium'),
    ]
    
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
    
    # 🆕 SYSTÈME D'ABONNEMENT
    subscription_type = models.CharField(
        max_length=10, 
        choices=SUBSCRIPTION_CHOICES, 
        default='FREE',
        help_text="Type d'abonnement de l'utilisateur"
    )
    subscription_expires = models.DateTimeField(
        null=True, 
        blank=True,
        help_text="Date d'expiration de l'abonnement payant (NULL = permanent)"
    )
    subscription_started = models.DateTimeField(
        null=True,
        blank=True,
        help_text="Date de début de l'abonnement actuel"
    )
    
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
    
    def get_avatar_url(self):
        """Retourne l'avatar uploadé ou génère un avatar par défaut"""
        if self.avatar_url:
            url = self.avatar_url
            if url.startswith('http://'):
                url = url.replace('http://', 'https://', 1)
            return url
        return f"https://ui-avatars.com/api/?name={self.username}&background={self.avatar_color.replace('#', '')}&color=fff&size=200&bold=true"
    
    # ===========================================================================
    # 🔥 CORRECTION CRITIQUE: MÉTHODES DE VÉRIFICATION D'ACCÈS
    # ===========================================================================
    
    def is_subscription_active(self):
        """Vérifie si l'abonnement est encore valide"""
        if self.subscription_type == 'FREE':
            return True
        
        # Si pas de date d'expiration = abonnement permanent
        if not self.subscription_expires:
            return True
        
        return timezone.now() < self.subscription_expires

    def can_access_ai_level(self, level):
        """
        🔒 CORRECTION DU BUG PREMIUM
        
        Vérifie si l'utilisateur peut accéder à ce niveau d'IA
        
        Args:
            level (int): Niveau demandé (1-5)
            
        Returns:
            bool: True si autorisé, False sinon
            
        Règles:
            - FREE: Niveaux 1-2 uniquement
            - PREMIUM/STUDENT (actif): Tous les niveaux (1-5)
            - PREMIUM/STUDENT (expiré): Reset à FREE → Niveaux 1-2
        """
        # 🔥 CORRECTION 1: Utilisateurs gratuits
        if self.subscription_type == 'FREE':
            is_allowed = level in [1, 2]
            
            # Log pour débogage
            if not is_allowed:
                print(f"🚫 [ACCESS DENIED] {self.username} (FREE) tente niveau {level}")
            else:
                print(f"✅ [ACCESS OK] {self.username} (FREE) accède au niveau {level}")
            
            return is_allowed  # ✅ FIX: Retourne correctement True/False
        
        # 🔥 CORRECTION 2: Vérifier expiration (PREMIUM/STUDENT uniquement)
        if self.subscription_expires and timezone.now() > self.subscription_expires:
            print(f"⚠️ [EXPIRED] Abonnement expiré pour {self.username}, reset à FREE")
            self.subscription_type = 'FREE'
            self.subscription_expires = None
            self.save()
            
            # Après reset, vérifier à nouveau
            is_allowed = level in [1, 2]
            print(f"{'✅' if is_allowed else '🚫'} [POST-RESET] {self.username} niveau {level}")
            return is_allowed
        
        # 🔥 CORRECTION 3: Premium/Student actif = accès complet
        print(f"✅ [PREMIUM/STUDENT] {self.username} ({self.subscription_type}) accède au niveau {level}")
        return True

    def can_access_multiplayer(self):
        """Vérifie si l'utilisateur peut accéder au multijoueur"""
        if self.subscription_type == 'FREE':
            return False
        
        # Vérifier expiration seulement si date existe
        if self.subscription_expires and timezone.now() > self.subscription_expires:
            print(f"⚠️ Abonnement expiré pour {self.username}, reset à FREE")
            self.subscription_type = 'FREE'
            self.save()
            return False
        
        return True

    def can_access_lessons(self):
        """Vérifie si l'utilisateur peut accéder aux cours"""
        if self.subscription_type == 'FREE':
            return False
        
        # Vérifier expiration seulement si date existe
        if self.subscription_expires and timezone.now() > self.subscription_expires:
            print(f"⚠️ Abonnement expiré pour {self.username}, reset à FREE")
            self.subscription_type = 'FREE'
            self.save()
            return False
        
        return self.subscription_type in ['STUDENT', 'PREMIUM']

    def upgrade_subscription(self, subscription_type, duration_days=None):
        """Met à niveau l'abonnement
        
        Args:
            subscription_type: 'STUDENT' ou 'PREMIUM'
            duration_days: Nombre de jours (None = permanent)
        """
        if subscription_type not in ['STUDENT', 'PREMIUM']:
            raise ValueError("Type d'abonnement invalide")
        
        self.subscription_type = subscription_type
        self.subscription_started = timezone.now()
        
        # Si duration_days est None, abonnement permanent
        if duration_days is not None:
            self.subscription_expires = timezone.now() + timedelta(days=duration_days)
        else:
            self.subscription_expires = None  # Permanent
        
        self.save()
        print(f"✅ {self.username} upgraded to {subscription_type} (expires: {self.subscription_expires or 'PERMANENT'})")
    
    def to_dict(self):
        return {
            'id': self.id,
            'username': self.username,
            'avatar_color': self.avatar_color,
            'avatar_initials': self.avatar_initials,
            'avatar_url': self.get_avatar_url(),
            'bio': self.bio,
            'games_played': self.games_played,
            'wins': self.wins,
            'losses': self.losses,
            'rating': self.rating,
            # 🆕 INFOS ABONNEMENT
            'subscription_type': self.subscription_type,
            'subscription_active': self.is_subscription_active(),
            'subscription_expires': self.subscription_expires.isoformat() if self.subscription_expires else None,
            'can_multiplayer': self.can_access_multiplayer(),
            'can_lessons': self.can_access_lessons(),
        }
    
    def __str__(self):
        return f"{self.username} ({self.subscription_type})"
    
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
                profile = PlayerProfile.objects.get(username=self.username)
                self.profile = profile
                print(f"✅ Profil trouvé: {self.username} - {profile.subscription_type}")
            except PlayerProfile.DoesNotExist:
                print(f"⚠️ Pas de profil pour {self.username}")
                self.profile = None
    
        super().save(*args, **kwargs)
    
    def to_dict(self):
        profile_data = {}
        if self.profile:
            profile_data = {
                'avatar_color': self.profile.avatar_color,
                'avatar_initials': self.profile.avatar_initials,
                'avatar_url': self.profile.get_avatar_url(),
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
            avatar_url = profile.get_avatar_url()
        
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


class PremiumRequest(models.Model):
    """Modèle pour stocker les demandes d'accès premium"""
    
    STATUS_CHOICES = [
        ('PENDING', 'En attente'),
        ('APPROVED', 'Approuvée'),
        ('REJECTED', 'Rejetée'),
    ]
    
    ACCESS_TYPE_CHOICES = [
        ('PREMIUM', 'Premium'),
        ('STUDENT', 'Étudiant'),
    ]
    
    # Informations personnelles
    full_name = models.CharField(max_length=255, default='', blank=True)
    username = models.CharField(max_length=100, db_index=True)
    email = models.EmailField()
    phone = models.CharField(max_length=20, blank=True)
    reason = models.TextField()
    access_type = models.CharField(
        max_length=10, 
        choices=ACCESS_TYPE_CHOICES,
        default='PREMIUM'
    )
    status = models.CharField(
        max_length=10,
        choices=STATUS_CHOICES,
        default='PENDING'
    )
    
    # Dates
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    reviewed_at = models.DateTimeField(null=True, blank=True)
    
    # Notes admin
    admin_notes = models.TextField(blank=True, help_text="Notes de l'administrateur")
    
    class Meta:
        ordering = ['-created_at']
        verbose_name = "Demande Premium"
        verbose_name_plural = "Demandes Premium"
    
    def __str__(self):
        return f"{self.username} - {self.access_type} ({self.status})"
    
    def approve(self, duration_days=None):
        """Approuver la demande et activer l'abonnement
        
        Args:
            duration_days: Nombre de jours (None = permanent)
        """
        self.status = 'APPROVED'
        self.reviewed_at = timezone.now()
        self.save()
        
        # Activer l'abonnement
        profile, created = PlayerProfile.objects.get_or_create(
            username=self.username
        )
        profile.upgrade_subscription(self.access_type, duration_days)
        
        print(f"✅ Demande approuvée pour {self.username}")
    
    def reject(self, admin_notes=''):
        """Rejeter la demande"""
        self.status = 'REJECTED'
        self.reviewed_at = timezone.now()
        if admin_notes:
            self.admin_notes = admin_notes
        self.save()
        
        print(f"❌ Demande rejetée pour {self.username}")
        