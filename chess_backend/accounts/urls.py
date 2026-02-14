# accounts/urls.py
from django.urls import path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from . import views

urlpatterns = [
    # ═══════════════════════════════════════════════════════════════
    # AUTHENTIFICATION
    # ═══════════════════════════════════════════════════════════════
    
    # Register
    path('register/', views.RegisterView.as_view(), name='register'),
    
    # Login (2 options: JWT standard ou custom)
    path('login/', views.login_view, name='login'),  # Custom avec infos profil
    path('token/', TokenObtainPairView.as_view(), name='token_obtain_pair'),  # JWT standard
    path('token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    
    # Info utilisateur
    path('me/', views.get_user_info, name='user_info'),
    
    # ═══════════════════════════════════════════════════════════════
    # PAIEMENTS
    # ═══════════════════════════════════════════════════════════════
    
    # Initier un paiement
    path('payments/initiate/', views.initiate_payment, name='initiate_payment'),
    
    # Historique des paiements
    path('payments/history/', views.payment_history, name='payment_history'),
    
    # Webhooks (pas de protection JWT car appelés par les providers)
    path('webhooks/natcash/', views.natcash_webhook, name='natcash_webhook'),
    path('webhooks/moncash/', views.moncash_webhook, name='moncash_webhook'),
    path('webhooks/stripe/', views.stripe_webhook, name='stripe_webhook'),
    
    # Admin: Confirmation manuelle
    path('payments/confirm/<int:payment_id>/', views.admin_confirm_payment, name='admin_confirm_payment'),
]