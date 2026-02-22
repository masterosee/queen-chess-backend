# chess_backend/game/urls.py

from django.urls import path
from accounts.views import initiate_payment, payment_history  # Ligne à ajouter en haut
from . import views
from . import ai_views
from . import health_views
from . import premium_views

app_name = 'game'

urlpatterns = [
    path('test/', views.test_connection, name='test_connection'),
    path('payments/initiate/', initiate_payment, name='initiate_payment'),
    path('payments/history/', payment_history, name='payment_history'),
    
    path('health/', views.health_check, name='health_check'),
    path('create/', views.create_game, name='create_game'),
    path('list/', views.list_games, name='list_games'),
    path('games/<int:game_id>/', views.get_game_details, name='get_game_details'),
    path('<int:game_id>/join/', views.join_game, name='join_game'),
    path('profiles/get-or-create/', views.get_or_create_profile, name='get_or_create_profile'),
    path('<int:game_id>/move/', views.make_move, name='make_move'),
    path('<int:game_id>/surrender/', views.surrender_game, name='surrender_game'),  # ✅ AJOUTER
    path('<int:game_id>/state/', views.game_state, name='game_state'),
    
    # GESTION DES PROFILS
    # path('profiles/create/', views.create_profile, name='create_profile'),  # ❌ SUPPRIMÉ - Utilisez get-or-create à la place
    path('profiles/', views.list_profiles, name='list_profiles'),
    path('profiles/<str:username>/', views.get_profile, name='get_profile'),
    path('profiles/<str:username>/update/', views.update_profile, name='update_profile'),
    path('profiles/<str:username>/avatar/', views.upload_avatar, name='upload_avatar'),
    path('profiles/<str:username>/avatar/delete/', views.delete_avatar, name='delete_avatar'),
    
    # GESTION DU CHAT
    path('<int:game_id>/messages/', views.chat_messages, name='chat_messages'),
    path('<int:game_id>/messages/send/', views.send_chat_message, name='send_chat_message'),
    
    # 🆕 GESTION PREMIUM
    path('premium/request-access/', premium_views.request_premium_access, name='request_premium_access'),
    path('premium/status/<str:username>/', premium_views.subscription_status, name='subscription_status'),
    path('premium/upgrade/<str:username>/', premium_views.upgrade_subscription, name='upgrade_subscription'),
    
    # IA ET HEALTH
    path('ai-move/', ai_views.get_ai_move, name='get_ai_move'),
    path('health/', health_views.health_check, name='health_check'),
]