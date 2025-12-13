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
    list_display = ['id', 'username', 'color', 'game', 'connected', 'joined_at']
    list_filter = ['color', 'connected']
    search_fields = ['username', 'game__id']
    readonly_fields = ['joined_at']

@admin.register(Move)
class MoveAdmin(admin.ModelAdmin):
    list_display = ['id', 'game', 'player', 'from_square', 'to_square', 'move_number', 'timestamp']
    list_filter = ['timestamp']
    search_fields = ['game__id', 'player__username']
    readonly_fields = ['timestamp', 'fen_after']
    ordering = ['-timestamp']