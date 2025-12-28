# game/admin.py
from django.contrib import admin
from .models import Game, Player, Move

@admin.register(Game)
class GameAdmin(admin.ModelAdmin):
    list_display = ['id', 'status', 'current_turn', 'winner', 'created_at', 'player_count']
    list_filter = ['status', 'created_at']
    search_fields = ['id']
    readonly_fields = ['created_at', 'updated_at', 'fen']
    
    def player_count(self, obj):
        return obj.players.count()
    player_count.short_description = 'Joueurs'

@admin.register(Player)
class PlayerAdmin(admin.ModelAdmin):
    # Corrigé: utilisez 'user_id' et 'display_name' au lieu de 'username'
    list_display = ['id', 'user_id', 'display_name', 'email', 'color', 'game', 'connected', 'joined_at']
    list_filter = ['color', 'connected', 'joined_at']
    search_fields = ['user_id', 'display_name', 'email', 'game__id']
    readonly_fields = ['joined_at', 'created_at', 'updated_at']
    
    def get_queryset(self, request):
        # Optimise les requêtes en préchargeant la relation 'game'
        return super().get_queryset(request).select_related('game')

@admin.register(Move)
class MoveAdmin(admin.ModelAdmin):
    # Corrigé: utilisez 'player__display_name' au lieu de 'player__username'
    list_display = ['id', 'game', 'player_display', 'from_square', 'to_square', 'move_number', 'timestamp']
    list_filter = ['timestamp', 'game']
    search_fields = ['game__id', 'player__user_id', 'player__display_name']
    readonly_fields = ['timestamp', 'fen_after']
    ordering = ['-timestamp']
    
    def player_display(self, obj):
        """Affiche le nom du joueur de manière sécurisée"""
        if obj.player:
            return obj.player.display_name or obj.player.user_id
        return "N/A"
    player_display.short_description = 'Joueur'
    
    def get_queryset(self, request):
        # Optimise les requêtes
        return super().get_queryset(request).select_related('game', 'player')