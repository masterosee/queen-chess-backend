# game/admin.py
from django.contrib import admin
from .models import (
    Game, Player, Move, ChatMessage, 
    PlayerProfile, PremiumRequest  # Ajoutez PremiumRequest
)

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


# ... vos autres admin classes ...

@admin.register(PremiumRequest)
class PremiumRequestAdmin(admin.ModelAdmin):
    list_display = ['username', 'full_name', 'email', 'phone', 'access_type', 'status', 'created_at']
    list_filter = ['status', 'access_type', 'created_at']
    search_fields = ['username', 'email', 'phone']
    readonly_fields = ['created_at', 'updated_at']
    
    fieldsets = (
        ('Informations de la demande', {
            'fields': ('username', 'email', 'access_type', 'reason')
        }),
        ('Statut', {
            'fields': ('status', 'admin_notes', 'reviewed_at')
        }),
        ('Dates', {
            'fields': ('created_at', 'updated_at')
        }),
    )
    
    actions = ['approve_requests', 'reject_requests']
    
    def approve_requests(self, request, queryset):
        """Action pour approuver les demandes sélectionnées"""
        count = 0
        for premium_request in queryset:
            if premium_request.status == 'PENDING':
                premium_request.approve(duration_days=30)
                count += 1
        
        self.message_user(request, f'{count} demande(s) approuvée(s)')
    approve_requests.short_description = "✅ Approuver les demandes sélectionnées"
    
    def reject_requests(self, request, queryset):
        """Action pour rejeter les demandes sélectionnées"""
        count = 0
        for premium_request in queryset:
            if premium_request.status == 'PENDING':
                premium_request.reject()
                count += 1
        
        self.message_user(request, f'{count} demande(s) rejetée(s)')
    reject_requests.short_description = "❌ Rejeter les demandes sélectionnées"    
@admin.register(PlayerProfile)
class PlayerProfileAdmin(admin.ModelAdmin):
    list_display = ['username', 'subscription_type', 'rating', 'wins', 'losses', 'created_at']
    list_editable = ['subscription_type']
    list_filter = ['subscription_type', 'created_at']
    search_fields = ['username']
    
    fieldsets = (
        ('Informations principales', {
            'fields': ('username', 'subscription_type', 'bio')
        }),
        ('Abonnement', {
            'fields': ('subscription_started', 'subscription_expires')
        }),
        ('Avatar', {
            'fields': ('avatar_url', 'avatar_color', 'avatar_initials', 'avatar_image')
        }),
        ('Statistiques', {
            'fields': ('rating', 'wins', 'losses', 'games_played')
        }),
    )
