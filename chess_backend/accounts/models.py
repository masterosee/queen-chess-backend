# accounts/models.py
from django.db import models
from django.contrib.auth.models import User
from django.db.models.signals import post_save
from django.dispatch import receiver
from game.models import PlayerProfile


class Payment(models.Model):
    """Historique des paiements"""
    
    PAYMENT_METHOD_CHOICES = [
        ('NATCASH', 'Natcash'),
        ('MONCASH', 'Moncash'),
        ('STRIPE', 'Stripe'),
    ]
    
    STATUS_CHOICES = [
        ('PENDING', 'En attente'),
        ('COMPLETED', 'Complété'),
        ('FAILED', 'Échoué'),
        ('REFUNDED', 'Remboursé'),
    ]
    
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='payments')
    amount = models.DecimalField(max_digits=10, decimal_places=2, help_text="Montant en HTG ou USD")
    currency = models.CharField(max_length=3, default='HTG', help_text="HTG, USD")
    payment_method = models.CharField(max_length=10, choices=PAYMENT_METHOD_CHOICES)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='PENDING')
    
    # Détails transaction
    transaction_id = models.CharField(max_length=255, unique=True, help_text="ID transaction provider")
    subscription_type = models.CharField(max_length=10, help_text="STUDENT ou PREMIUM")
    duration_days = models.IntegerField(null=True, blank=True, help_text="Durée en jours (null = permanent)")
    
    # Métadonnées
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    metadata = models.JSONField(default=dict, blank=True, help_text="Données additionnelles du webhook")
    
    class Meta:
        ordering = ['-created_at']
        verbose_name = "Paiement"
        verbose_name_plural = "Paiements"
    
    def __str__(self):
        return f"{self.user.username} - {self.amount} {self.currency} ({self.status})"
    
    def complete_payment(self):
        """Marquer le paiement comme complété et activer l'abonnement"""
        # Si DÉJÀ complété, ne rien refaire
        if self.status == 'COMPLETED':
            return False
        
        self.status = 'COMPLETED'
        self.save()
        
        # Activer l'abonnement
        profile = PlayerProfile.objects.get(username=self.user.username)
        profile.upgrade_subscription(self.subscription_type, self.duration_days)
        
        print(f"✅ Paiement complété et abonnement activé pour {self.user.username}")
        return True


# ══════════════════════════════════════════════════════════════════
# SIGNAL: Créer automatiquement PlayerProfile quand User est créé
# ══════════════════════════════════════════════════════════════════

@receiver(post_save, sender=User)
def create_player_profile(sender, instance, created, **kwargs):
    """Créer automatiquement un PlayerProfile (FREE) quand un User est créé"""
    if created:
        PlayerProfile.objects.get_or_create(
            username=instance.username,
            defaults={
                'subscription_type': 'FREE',
                'avatar_initials': instance.username[:2].upper() if len(instance.username) >= 2 else instance.username[0].upper()
            }
        )
        print(f"✅ PlayerProfile FREE créé automatiquement pour: {instance.username}")


@receiver(post_save, sender=User)
def save_player_profile(sender, instance, **kwargs):
    """Synchroniser le PlayerProfile si le username change"""
    try:
        profile = PlayerProfile.objects.get(username=instance.username)
        # Le profil existe déjà, rien à faire
    except PlayerProfile.DoesNotExist:
        # Le profil n'existe pas, le créer
        PlayerProfile.objects.create(
            username=instance.username,
            subscription_type='FREE',
            avatar_initials=instance.username[:2].upper() if len(instance.username) >= 2 else instance.username[0].upper()
        )
        print(f"✅ PlayerProfile créé pour utilisateur existant: {instance.username}")
        
        