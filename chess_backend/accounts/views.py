# accounts/views.py - VERSION CORRIGÉE FINALE
from rest_framework import generics, status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework_simplejwt.tokens import RefreshToken
from django.contrib.auth.models import User
from django.contrib.auth import authenticate
from rest_framework import serializers
from game.models import PlayerProfile
from .models import Payment
import stripe
import hmac
import hashlib
import json
from django.conf import settings
from django.views.decorators.csrf import csrf_exempt
from django.utils.decorators import method_decorator


# ══════════════════════════════════════════════════════════════════
# SERIALIZERS
# ══════════════════════════════════════════════════════════════════

class RegisterSerializer(serializers.ModelSerializer):
    """Serializer pour l'inscription"""
    
    class Meta:
        model = User
        fields = ('username', 'email', 'password')
        extra_kwargs = {
            'password': {'write_only': True},
            'email': {'required': True}
        }

    def validate_username(self, value):
        """Vérifier que le username n'existe pas déjà"""
        if User.objects.filter(username=value).exists():
            raise serializers.ValidationError("Ce nom d'utilisateur existe déjà")
        return value
    
    def validate_email(self, value):
        """Vérifier que l'email n'existe pas déjà"""
        if User.objects.filter(email=value).exists():
            raise serializers.ValidationError("Cet email est déjà utilisé")
        return value

    def create(self, validated_data):
        """Créer l'utilisateur de façon sécurisée"""
        user = User.objects.create_user(
            username=validated_data['username'],
            email=validated_data['email'],
            password=validated_data['password']
        )
        
        print(f"✅ Nouvel utilisateur créé: {user.username}")
        return user


class UserSerializer(serializers.ModelSerializer):
    """Serializer pour les infos utilisateur - VERSION CORRIGÉE"""
    
    subscription_type = serializers.SerializerMethodField()
    subscription_active = serializers.SerializerMethodField()
    can_multiplayer = serializers.SerializerMethodField()
    can_lessons = serializers.SerializerMethodField()
    avatar_url = serializers.SerializerMethodField()
    
    class Meta:
        model = User
        fields = ('id', 'username', 'email', 'subscription_type', 'subscription_active', 
                  'can_multiplayer', 'can_lessons', 'avatar_url')
    
    def get_subscription_type(self, obj):
        """✅ CORRIGÉ: Forcer la récupération du subscription_type"""
        try:
            # Chercher le profil
            profile = PlayerProfile.objects.filter(username=obj.username).first()
            
            if profile:
                sub_type = profile.subscription_type
                print(f"✅ [SERIALIZER] Profile trouvé pour {obj.username}: {sub_type}")
                return sub_type
            else:
                print(f"⚠️ [SERIALIZER] Pas de profile pour {obj.username}, création...")
                # Créer le profil s'il n'existe pas
                profile = PlayerProfile.objects.create(
                    username=obj.username,
                    subscription_type='FREE',
                    avatar_initials=obj.username[:2].upper()
                )
                return 'FREE'
        except Exception as e:
            print(f"❌ [SERIALIZER] Erreur get_subscription_type: {e}")
            return 'FREE'
    
    def get_subscription_active(self, obj):
        try:
            profile = PlayerProfile.objects.filter(username=obj.username).first()
            return profile.is_subscription_active() if profile else True
        except:
            return True
    
    def get_can_multiplayer(self, obj):
        try:
            profile = PlayerProfile.objects.filter(username=obj.username).first()
            return profile.can_access_multiplayer() if profile else False
        except:
            return False
    
    def get_can_lessons(self, obj):
        try:
            profile = PlayerProfile.objects.filter(username=obj.username).first()
            return profile.can_access_lessons() if profile else False
        except:
            return False
    
    def get_avatar_url(self, obj):
        try:
            profile = PlayerProfile.objects.filter(username=obj.username).first()
            return profile.get_avatar_url() if profile else None
        except:
            return None


# ══════════════════════════════════════════════════════════════════
# VUES AUTHENTIFICATION
# ══════════════════════════════════════════════════════════════════

class RegisterView(generics.CreateAPIView):
    """Vue pour l'inscription avec création auto de PlayerProfile"""
    queryset = User.objects.all()
    permission_classes = (AllowAny,)
    serializer_class = RegisterSerializer
    
    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        
        # Générer les tokens JWT
        refresh = RefreshToken.for_user(user)
        
        # Récupérer le profil (créé automatiquement par signal)
        profile, created = PlayerProfile.objects.get_or_create(
            username=user.username,
            defaults={
                'subscription_type': 'FREE',
                'avatar_initials': user.username[:2].upper()
            }
        )
        
        user_data = UserSerializer(user).data
        print(f"✅ [REGISTER] User data: {user_data}")
        
        return Response({
            'user': user_data,
            'tokens': {
                'refresh': str(refresh),
                'access': str(refresh.access_token),
            },
            'message': 'Inscription réussie ! Compte FREE créé.'
        }, status=status.HTTP_201_CREATED)


@api_view(['POST'])
@permission_classes([AllowAny])
def login_view(request):
    """Login custom avec retour des infos de profil - VERSION CORRIGÉE"""
    username = request.data.get('username')
    password = request.data.get('password')
    
    if not username or not password:
        return Response({
            'error': 'Username et password requis'
        }, status=status.HTTP_400_BAD_REQUEST)
    
    user = authenticate(username=username, password=password)
    
    if user is None:
        return Response({
            'error': 'Identifiants invalides'
        }, status=status.HTTP_401_UNAUTHORIZED)
    
    # Générer les tokens JWT
    refresh = RefreshToken.for_user(user)
    
    # ✅ CORRECTION: S'assurer que le PlayerProfile existe
    profile, created = PlayerProfile.objects.get_or_create(
        username=user.username,
        defaults={
            'subscription_type': 'FREE',
            'avatar_initials': user.username[:2].upper()
        }
    )
    
    if created:
        print(f"⚠️ PlayerProfile créé rétroactivement pour: {user.username}")
    
    # ✅ CORRECTION: Forcer le refresh depuis la DB
    profile.refresh_from_db()
    
    user_data = UserSerializer(user).data
    
    print(f"\n{'='*60}")
    print(f"✅ [LOGIN] User: {user.username}")
    print(f"✅ [LOGIN] Profile subscription: {profile.subscription_type}")
    print(f"✅ [LOGIN] Data renvoyée: {user_data}")
    print(f"{'='*60}\n")
    
    return Response({
        'user': user_data,
        'tokens': {
            'refresh': str(refresh),
            'access': str(refresh.access_token),
        },
        'message': 'Connexion réussie'
    }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_user_info(request):
    """Récupérer les infos de l'utilisateur connecté - VERSION CORRIGÉE"""
    
    # ✅ CORRECTION: Forcer le refresh du profil depuis la DB
    try:
        profile = PlayerProfile.objects.get(username=request.user.username)
        profile.refresh_from_db()
        print(f"✅ [GET_USER_INFO] Profile subscription pour {request.user.username}: {profile.subscription_type}")
    except PlayerProfile.DoesNotExist:
        print(f"⚠️ [GET_USER_INFO] Création profile pour {request.user.username}")
        profile = PlayerProfile.objects.create(
            username=request.user.username,
            subscription_type='FREE',
            avatar_initials=request.user.username[:2].upper()
        )
    
    user_data = UserSerializer(request.user).data
    
    print(f"\n{'='*60}")
    print(f"✅ [GET_USER_INFO] User: {request.user.username}")
    print(f"✅ [GET_USER_INFO] Data renvoyée: {user_data}")
    print(f"{'='*60}\n")
    
    return Response({
        'user': user_data
    }, status=status.HTTP_200_OK)


# ══════════════════════════════════════════════════════════════════
# VUES PAIEMENTS
# ══════════════════════════════════════════════════════════════════

@api_view(['POST'])
@permission_classes([AllowAny])
def initiate_payment(request):
    """Initier un paiement"""
    try:
        username = request.data.get('username')
        payment_method = request.data.get('payment_method')
        subscription_type = request.data.get('subscription_type')
        duration_days = request.data.get('duration_days')
        amount = request.data.get('amount')
        currency = request.data.get('currency', 'HTG')
        
        if not username:
            return Response({
                'error': 'Username requis'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        try:
            user = User.objects.get(username=username)
        except User.DoesNotExist:
            return Response({
                'error': 'Utilisateur non trouvé'
            }, status=status.HTTP_404_NOT_FOUND)
        
        if payment_method not in ['NATCASH', 'MONCASH', 'STRIPE']:
            return Response({
                'error': 'Méthode de paiement invalide'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        if subscription_type not in ['STUDENT', 'PREMIUM']:
            return Response({
                'error': 'Type d\'abonnement invalide'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        if not amount or float(amount) <= 0:
            return Response({
                'error': 'Montant invalide'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        payment = Payment.objects.create(
            user=user,
            amount=amount,
            currency=currency,
            payment_method=payment_method,
            subscription_type=subscription_type,
            duration_days=duration_days,
            transaction_id=f"PENDING_{user.id}_{Payment.objects.count() + 1}",
            status='PENDING'
        )
        
        print(f"💰 Paiement initié: {payment.transaction_id}")
        
        response_data = {
            'payment_id': payment.id,
            'transaction_id': payment.transaction_id,
            'amount': float(payment.amount),
            'currency': payment.currency,
            'status': payment.status,
        }
        
        if payment_method == 'NATCASH':
            response_data['payment_url'] = None
            response_data['instructions'] = {
                'method': 'NATCASH',
                'phone': '3838-1234',
                'reference': payment.transaction_id,
                'message': f'Envoyez {amount} HTG via Natcash au 3838-1234 avec la référence: {payment.transaction_id}'
            }
        
        elif payment_method == 'MONCASH':
            response_data['payment_url'] = None
            response_data['instructions'] = {
                'method': 'MONCASH',
                'phone': '2222-1234',
                'reference': payment.transaction_id,
                'message': f'Envoyez {amount} HTG via Moncash au 2222-1234 avec la référence: {payment.transaction_id}'
            }
        
        elif payment_method == 'STRIPE':
            response_data['payment_url'] = 'https://stripe.com/payment'
            response_data['instructions'] = {
                'method': 'STRIPE',
                'message': 'Paiement Stripe sera disponible bientôt',
                'client_secret': None
            }
        
        return Response(response_data, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f"❌ Erreur initiate_payment: {e}")
        import traceback
        traceback.print_exc()
        return Response({
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


@api_view(['GET'])
@permission_classes([AllowAny])
def payment_history(request):
    """Historique des paiements d'un utilisateur"""
    try:
        username = request.GET.get('username')
        
        if not username:
            return Response({
                'error': 'Paramètre username requis'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        try:
            user = User.objects.get(username=username)
        except User.DoesNotExist:
            return Response({
                'payments': [],
                'count': 0,
                'message': 'Utilisateur non trouvé'
            }, status=status.HTTP_200_OK)
        
        payments = Payment.objects.filter(user=user).order_by('-created_at')[:20]
        
        payments_data = []
        for payment in payments:
            payments_data.append({
                'id': payment.id,
                'amount': float(payment.amount),
                'currency': payment.currency,
                'payment_method': payment.payment_method,
                'subscription_type': payment.subscription_type,
                'duration_days': payment.duration_days,
                'status': payment.status,
                'transaction_id': payment.transaction_id,
                'created_at': payment.created_at.isoformat(),
            })
        
        return Response({
            'payments': payments_data,
            'count': len(payments_data)
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        print(f"❌ Erreur payment_history: {e}")
        import traceback
        traceback.print_exc()
        return Response({
            'error': str(e)
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


# ══════════════════════════════════════════════════════════════════
# WEBHOOKS PAIEMENTS
# ══════════════════════════════════════════════════════════════════

@csrf_exempt
@api_view(['POST'])
@permission_classes([AllowAny])
def natcash_webhook(request):
    """Webhook Natcash pour confirmation de paiement"""
    try:
        data = request.data
        transaction_id = data.get('transaction_id')
        status_natcash = data.get('status')
        
        print(f"📥 Webhook Natcash reçu: {transaction_id} - {status_natcash}")
        
        if status_natcash == 'completed':
            payment = Payment.objects.get(transaction_id=transaction_id)
            payment.metadata = data
            payment.complete_payment()
            
            return Response({
                'success': True,
                'message': 'Paiement confirmé'
            }, status=status.HTTP_200_OK)
        
        return Response({
            'success': True,
            'message': 'Webhook reçu'
        }, status=status.HTTP_200_OK)
        
    except Payment.DoesNotExist:
        print(f"❌ Transaction introuvable: {transaction_id}")
        return Response({'error': 'Transaction introuvable'}, status=404)
    except Exception as e:
        print(f"❌ Erreur webhook Natcash: {e}")
        return Response({'error': str(e)}, status=500)


@csrf_exempt
@api_view(['POST'])
@permission_classes([AllowAny])
def moncash_webhook(request):
    """Webhook Moncash pour confirmation de paiement"""
    try:
        data = request.data
        transaction_id = data.get('transactionId')
        status_moncash = data.get('status')
        
        print(f"📥 Webhook Moncash reçu: {transaction_id} - {status_moncash}")
        
        if status_moncash == 'SUCCESS':
            payment = Payment.objects.get(transaction_id=transaction_id)
            payment.metadata = data
            payment.complete_payment()
            
            return Response({
                'success': True,
                'message': 'Paiement confirmé'
            }, status=status.HTTP_200_OK)
        
        return Response({
            'success': True,
            'message': 'Webhook reçu'
        }, status=status.HTTP_200_OK)
        
    except Payment.DoesNotExist:
        print(f"❌ Transaction introuvable: {transaction_id}")
        return Response({'error': 'Transaction introuvable'}, status=404)
    except Exception as e:
        print(f"❌ Erreur webhook Moncash: {e}")
        return Response({'error': str(e)}, status=500)


@csrf_exempt
@api_view(['POST'])
@permission_classes([AllowAny])
def stripe_webhook(request):
    """Webhook Stripe pour confirmation de paiement"""
    try:
        payload = request.body
        sig_header = request.META.get('HTTP_STRIPE_SIGNATURE')
        
        webhook_secret = getattr(settings, 'STRIPE_WEBHOOK_SECRET', None)
        
        if webhook_secret:
            try:
                event = stripe.Webhook.construct_event(
                    payload, sig_header, webhook_secret
                )
            except ValueError:
                return Response({'error': 'Payload invalide'}, status=400)
            except stripe.error.SignatureVerificationError:
                return Response({'error': 'Signature invalide'}, status=400)
        else:
            event = json.loads(payload)
        
        if event['type'] == 'payment_intent.succeeded':
            payment_intent = event['data']['object']
            transaction_id = payment_intent.get('metadata', {}).get('transaction_id')
            
            if transaction_id:
                payment = Payment.objects.get(transaction_id=transaction_id)
                payment.metadata = payment_intent
                payment.complete_payment()
                
                print(f"✅ Paiement Stripe confirmé: {transaction_id}")
        
        return Response({'success': True}, status=200)
        
    except Payment.DoesNotExist:
        print(f"❌ Transaction introuvable")
        return Response({'error': 'Transaction introuvable'}, status=404)
    except Exception as e:
        print(f"❌ Erreur webhook Stripe: {e}")
        return Response({'error': str(e)}, status=500)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def admin_confirm_payment(request, payment_id):
    """Confirmer manuellement un paiement (Admin uniquement)"""
    if not request.user.is_staff:
        return Response({
            'error': 'Permission refusée'
        }, status=status.HTTP_403_FORBIDDEN)
    
    try:
        payment = Payment.objects.get(id=payment_id)
        
        if payment.status != 'PENDING':
            return Response({
                'error': 'Ce paiement ne peut pas être confirmé'
            }, status=status.HTTP_400_BAD_REQUEST)
        
        payment.complete_payment()
        
        return Response({
            'success': True,
            'message': f'Paiement confirmé pour {payment.user.username}'
        }, status=status.HTTP_200_OK)
        
    except Payment.DoesNotExist:
        return Response({
            'error': 'Paiement introuvable'
        }, status=status.HTTP_404_NOT_FOUND)