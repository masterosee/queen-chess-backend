# game/premium_views.py
"""
Vues pour la gestion des abonnements Premium/Gratuit
✅ VERSION CORRIGÉE - Ne crée plus automatiquement de profils FREE
"""
from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status
from .models import PlayerProfile, PremiumRequest
from django.utils import timezone
from django.views.decorators.csrf import csrf_exempt
import json


@api_view(['POST'])
@csrf_exempt  # Important pour les requêtes cross-origin
def request_premium_access(request):
    """
    Endpoint pour soumettre une demande d'accès premium - AVEC TOUS LES CHAMPS
    
    POST /api/premium/request-access/
    Body: {
        "username": "John",
        "full_name": "John Doe",
        "email": "john@example.com",
        "phone": "+509 1234 5678",
        "reason": "Je suis étudiant en échecs...",
        "access_type": "PREMIUM" ou "STUDENT"
    }
    """
    try:
        print(f"\n{'='*60}")
        print(f"📥 REQUÊTE REÇUE: request_premium_access")
        print(f"{'='*60}")
        print(f"Method: {request.method}")
        print(f"Content-Type: {request.content_type}")
        print(f"Data: {request.data}")
        print(f"{'='*60}\n")
        
        username = request.data.get('username')
        full_name = request.data.get('full_name')
        email = request.data.get('email')
        phone = request.data.get('phone')
        reason = request.data.get('reason')
        access_type = request.data.get('access_type', 'PREMIUM')
        
        # Validation
        if not username:
            print("❌ Validation échouée: Username manquant")
            return Response({
                'error': 'Username requis'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        if not full_name or len(full_name.strip()) < 3:
            print("❌ Validation échouée: Nom complet invalide")
            return Response({
                'error': 'Nom complet requis (minimum 3 caractères)'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        if not email or '@' not in email:
            print("❌ Validation échouée: Email invalide")
            return Response({
                'error': 'Email valide requis'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        if not phone or len(phone.strip()) < 8:
            print("❌ Validation échouée: Téléphone invalide")
            return Response({
                'error': 'Numéro de téléphone valide requis'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        if not reason or len(reason.strip()) < 20:
            print("❌ Validation échouée: Raison trop courte")
            return Response({
                'error': 'Raison requise (minimum 20 caractères)'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        if access_type not in ['PREMIUM', 'STUDENT']:
            access_type = 'PREMIUM'
        
        # 🆕 ENREGISTRER LA DEMANDE DANS LA BASE DE DONNÉES
        premium_request = PremiumRequest.objects.create(
            username=username,
            full_name=full_name,
            email=email,
            phone=phone,
            reason=reason,
            access_type=access_type,
            status='PENDING'
        )
        
        print(f"\n{'='*60}")
        print(f"✅ DEMANDE ENREGISTRÉE - ID #{premium_request.id}")
        print(f"{'='*60}")
        print(f"👤 Username: {username}")
        print(f"📝 Nom: {full_name}")
        print(f"📧 Email: {email}")
        print(f"📞 Tel: {phone}")
        print(f"🎯 Type: {access_type}")
        print(f"📝 Raison: {reason[:100]}...")
        print(f"{'='*60}\n")
        
        # ✅ CORRECTION: Ne PAS créer de profil ici
        # Le profil sera créé automatiquement par Player.save() dans models.py
        
        response_data = {
            'success': True,
            'message': 'Votre demande a été envoyée avec succès. '
                    'Vous recevrez une réponse par email sous 48h.',
            'request_id': premium_request.id,
            'username': username,
            'full_name': full_name,
            'email': email,
            'phone': phone,
            'access_type': access_type,
        }
        
        print(f"📤 Envoi de la réponse: {response_data}")
        
        return Response(response_data, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"\n{'='*60}")
        print(f"❌ ERREUR CRITIQUE dans request_premium_access")
        print(f"{'='*60}")
        print(f"Erreur: {e}")
        import traceback
        traceback.print_exc()
        print(f"{'='*60}\n")
        
        return Response({
            'error': f'Erreur serveur: {str(e)}'
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['POST'])
@csrf_exempt
def upgrade_subscription(request, username):
    """
    Endpoint ADMIN pour upgrader manuellement un utilisateur
    
    POST /api/premium/upgrade/<username>/
    Body: {
        "subscription_type": "PREMIUM" ou "STUDENT",
        "duration_days": 30
    }
    """
    try:
        print(f"\n{'='*60}")
        print(f"📥 UPGRADE REQUEST pour {username}")
        print(f"{'='*60}\n")
        
        subscription_type = request.data.get('subscription_type', 'PREMIUM')
        duration_days = request.data.get('duration_days', 30)
        
        if subscription_type not in ['PREMIUM', 'STUDENT']:
            return Response({
                'error': 'Type invalide (PREMIUM ou STUDENT uniquement)'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        try:
            profile = PlayerProfile.objects.get(username=username)
        except PlayerProfile.DoesNotExist:
            print(f"❌ Profil {username} introuvable")
            return Response({
                'error': f'Profil {username} introuvable'
            }, status=status.HTTP_404_NOT_FOUND)
        
        # Upgrade
        profile.upgrade_subscription(subscription_type, duration_days)
        
        print(f"✅ {username} upgraded to {subscription_type} for {duration_days} days")
        
        return Response({
            'success': True,
            'message': f'{username} upgraded to {subscription_type}',
            'subscription_type': profile.subscription_type,
            'expires_at': profile.subscription_expires.isoformat() if profile.subscription_expires else None,
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"❌ Erreur upgrade_subscription: {e}")
        import traceback
        traceback.print_exc()
        return Response({
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['GET'])
def subscription_status(request, username):
    """
    Récupérer le statut d'abonnement d'un utilisateur
    
    GET /api/premium/status/<username>/
    
    ⚠️ NE CRÉE PLUS automatiquement de profil ici!
    Le profil doit être créé au premier login via Player.save() dans models.py
    """
    try:
        try:
            profile = PlayerProfile.objects.get(username=username)
            
            # ✅ Vérifier si l'abonnement est expiré et le rétrograder
            if not profile.is_subscription_active() and profile.subscription_type != 'FREE':
                print(f"⚠️ Abonnement expiré pour {username}, rétrogradation vers FREE")
                profile.subscription_type = 'FREE'
                profile.save()
            
            return Response({
                'username': username,
                'subscription_type': profile.subscription_type,
                'is_active': profile.is_subscription_active(),
                'can_access_multiplayer': profile.can_access_multiplayer(),
                'can_access_lessons': profile.can_access_lessons(),
                'expires_at': profile.subscription_expires.isoformat() if profile.subscription_expires else None,
            }, status=status.HTTP_200_OK)
            
        except PlayerProfile.DoesNotExist:
            # ✅ CORRECTION: Ne plus créer automatiquement ici
            # Retourner un statut FREE par défaut sans créer de profil
            print(f"⚠️ Profil {username} non trouvé, retour statut FREE par défaut")
            return Response({
                'username': username,
                'subscription_type': 'FREE',
                'is_active': True,
                'can_access_multiplayer': False,
                'can_access_lessons': False,
                'expires_at': None,
            }, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"❌ Erreur subscription_status: {e}")
        import traceback
        traceback.print_exc()
        return Response({
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
