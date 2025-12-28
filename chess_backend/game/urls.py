# chess_backend/game/urls.py

from django.urls import path
from . import views
from . import ai_views  

app_name = 'game'

urlpatterns = [
    # ============================================
    # TEST DE CONNEXION
    # ============================================
    path('test/', views.test_connection, name='test_connection'),
    
    # ============================================
    # GESTION DES PARTIES
    # ============================================
    
    # Créer une nouvelle partie
    path('create/', views.create_game, name='create_game'),
    
    # Liste des parties disponibles
    path('list/', views.list_games, name='list_games'),
    
    # Récupérer les détails d'une partie (pour charger l'adversaire)
    path('games/<int:game_id>/', views.get_game_details, name='get_game_details'),
    
    # Rejoindre une partie existante
    path('<int:game_id>/join/', views.join_game, name='join_game'),
    
    # Faire un coup
    path('<int:game_id>/move/', views.make_move, name='make_move'),
    
    # État de la partie
    path('<int:game_id>/state/', views.game_state, name='game_state'),
    
    # ============================================
    # GESTION DES PROFILS (ORDRE IMPORTANT!)
    # ============================================
    
    # ⚠️ Routes spécifiques AVANT les routes avec paramètres
    
    # Créer un profil (DOIT ÊTRE EN PREMIER)
    path('profiles/create/', views.create_profile, name='create_profile'),
    
    # Liste de tous les profils (AVANT <username>)
    path('profiles/', views.list_profiles, name='list_profiles'),
    
    # Récupérer un profil par username
    path('profiles/<str:username>/', views.get_profile, name='get_profile'),
    
    # Mettre à jour un profil
    path('profiles/<str:username>/update/', views.update_profile, name='update_profile'),
    
    # Routes d'avatar
    path('profiles/<str:username>/avatar/', views.upload_avatar, name='upload_avatar'),
    path('profiles/<str:username>/avatar/delete/', views.delete_avatar, name='delete_avatar'),
    
    # ============================================
    # GESTION DU CHAT
    # ============================================
    
    # Messages d'une partie
    path('<int:game_id>/messages/', views.chat_messages, name='chat_messages'),
    
    # Envoyer un message
    path('<int:game_id>/messages/send/', views.send_chat_message, name='send_chat_message'),
    
    
    # ✅ Ajoutez JUSTE CECI à la fin
    path('ai-move/', ai_views.get_ai_move, name='get_ai_move'),
]