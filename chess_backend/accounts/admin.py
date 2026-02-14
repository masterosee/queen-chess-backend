# accounts/admin.py - VERSION FINALE CORRIGÉE
from django.contrib import admin
from django.contrib.auth.models import User
from django.contrib.auth.admin import UserAdmin as BaseUserAdmin
from django.utils.html import format_html
from django.urls import reverse
from django.utils.safestring import mark_safe
from .models import Payment
from game.models import PlayerProfile  # ✅ Import uniquement pour PlayerProfileInline


# ══════════════════════════════════════════════════════════════════
# INLINE: Afficher le profil dans la page User
# ══════════════════════════════════════════════════════════════════




# ══════════════════════════════════════════════════════════════════
# ADMIN: User avec profil
# ══════════════════════════════════════════════════════════════════

class UserAdmin(BaseUserAdmin):
    """Admin User avec profil intégré"""
    # ✅ LIGNE SUPPRIMÉE : inlines = (PlayerProfileInline,)
    
    list_display = ('username', 'email', 'subscription_badge', 'is_staff', 'date_joined')
    list_filter = ('is_staff', 'is_superuser', 'is_active', 'date_joined')
    search_fields = ('username', 'email')
    
    def subscription_badge(self, obj):
        """Badge coloré pour l'abonnement"""
        try:
            profile = PlayerProfile.objects.get(username=obj.username)
            colors = {
                'FREE': '#6c757d',
                'STUDENT': '#007bff',
                'PREMIUM': '#ffc107',
            }
            color = colors.get(profile.subscription_type, '#6c757d')
            active = '✓' if profile.is_subscription_active() else '✗'
            return format_html(
                '<span style="background: {}; color: white; padding: 3px 10px; border-radius: 3px; font-weight: bold;">{} {}</span>',
                color,
                profile.subscription_type,
                active
            )
        except PlayerProfile.DoesNotExist:
            return format_html('<span style="color: #dc3545;">Pas de profil</span>')
    
    subscription_badge.short_description = 'Abonnement'


# ══════════════════════════════════════════════════════════════════
# ADMIN: Paiements
# ══════════════════════════════════════════════════════════════════

@admin.register(Payment)
class PaymentAdmin(admin.ModelAdmin):
    """Gestion des paiements"""
    
    list_display = ('transaction_id', 'user_link', 'amount_display', 'payment_method', 
                    'subscription_type', 'status_badge', 'created_at')
    list_filter = ('status', 'payment_method', 'subscription_type', 'created_at')
    search_fields = ('transaction_id', 'user__username', 'user__email')
    readonly_fields = ('transaction_id', 'created_at', 'updated_at', 'metadata_display')
    date_hierarchy = 'created_at'
    
    fieldsets = (
        ('Transaction', {
            'fields': ('transaction_id', 'status', 'payment_method')
        }),
        ('Utilisateur', {
            'fields': ('user',)
        }),
        ('Montant', {
            'fields': ('amount', 'currency')
        }),
        ('Abonnement', {
            'fields': ('subscription_type', 'duration_days')
        }),
        ('Métadonnées', {
            'fields': ('metadata_display',),
            'classes': ('collapse',)
        }),
        ('Dates', {
            'fields': ('created_at', 'updated_at')
        }),
    )
    
    actions = ['approve_payments', 'reject_payments']
    
    def user_link(self, obj):
        """Lien vers l'utilisateur"""
        url = reverse('admin:auth_user_change', args=[obj.user.id])
        return format_html('<a href="{}">{}</a>', url, obj.user.username)
    user_link.short_description = 'Utilisateur'
    
    def amount_display(self, obj):
        """Affichage du montant avec devise"""
        return f"{obj.amount} {obj.currency}"
    amount_display.short_description = 'Montant'
    
    def status_badge(self, obj):
        """Badge coloré pour le statut"""
        colors = {
            'PENDING': '#ffc107',
            'COMPLETED': '#28a745',
            'FAILED': '#dc3545',
            'REFUNDED': '#6c757d',
        }
        color = colors.get(obj.status, '#6c757d')
        return format_html(
            '<span style="background: {}; color: white; padding: 3px 10px; border-radius: 3px; font-weight: bold;">{}</span>',
            color,
            obj.get_status_display()
        )
    status_badge.short_description = 'Statut'
    
    def metadata_display(self, obj):
        """Affichage formaté des métadonnées"""
        import json
        if obj.metadata:
            return format_html('<pre>{}</pre>', json.dumps(obj.metadata, indent=2))
        return '-'
    metadata_display.short_description = 'Métadonnées'
    
    def approve_payments(self, request, queryset):
        """Action: Approuver les paiements sélectionnés"""
        count = 0
        for payment in queryset.filter(status='PENDING'):
            payment.complete_payment()
            count += 1
        
        self.message_user(request, f'{count} paiement(s) approuvé(s) avec succès.')
    approve_payments.short_description = "✅ Approuver les paiements sélectionnés"
    
    def reject_payments(self, request, queryset):
        """Action: Rejeter les paiements sélectionnés"""
        count = queryset.filter(status='PENDING').update(status='FAILED')
        self.message_user(request, f'{count} paiement(s) rejeté(s).')
    reject_payments.short_description = "❌ Rejeter les paiements sélectionnés"


# ══════════════════════════════════════════════════════════════════
# ⚠️ SECTIONS SUPPRIMÉES (gérées dans game/admin.py)
# ══════════════════════════════════════════════════════════════════
# 
# ❌ @admin.register(PremiumRequest) → Maintenant dans game/admin.py
# ❌ @admin.register(PlayerProfile) → Maintenant dans game/admin.py
#
# ✅ PlayerProfileInline est CONSERVÉ ici pour l'afficher dans User
#
# ══════════════════════════════════════════════════════════════════


# ══════════════════════════════════════════════════════════════════
# REMPLACER L'ADMIN USER PAR DÉFAUT
# ══════════════════════════════════════════════════════════════════

admin.site.unregister(User)
admin.site.register(User, UserAdmin)

# Personnalisation du titre
admin.site.site_header = "Chess Backend - Administration"
admin.site.site_title = "Chess Admin"
admin.site.index_title = "Gestion du système d'échecs"

