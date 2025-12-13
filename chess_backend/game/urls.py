# chess_backend/game/urls.py

from django.urls import path
from . import views

app_name = 'game'

urlpatterns = [
    # ============================================
    # GESTION DES PARTIES
    # ============================================
    
    # Créer une nouvelle partie
    path('create/', views.create_game, name='create_game'),
    
    # Récupérer les détails d'une partie (pour charger l'adversaire)
    path('games/<int:game_id>/', views.get_game_details, name='get_game_details'),
    
    # Rejoindre une partie existante
    path('<int:game_id>/join/', views.join_game, name='join_game'),
    
    # Faire un coup
    path('<int:game_id>/move/', views.make_move, name='make_move'),
    
    # État de la partie
    path('<int:game_id>/state/', views.game_state, name='game_state'),
    
    # Liste des parties disponibles
    path('list/', views.list_games, name='list_games'),
    
    # ============================================
    # GESTION DES PROFILS
    # ============================================
    
    # Créer un profil
    path('profiles/create/', views.create_profile, name='create_profile'),
    
    # Récupérer ou créer un profil (doit être APRÈS create pour éviter conflit)
    path('profiles/<str:username>/', views.get_or_create_profile, name='get_profile'),
    
    # Mettre à jour un profil
    path('profiles/<str:username>/update/', views.update_profile, name='update_profile'),
    
    # Routes d'avatar
    path('profiles/<str:username>/avatar/', views.upload_avatar, name='upload_avatar'),
    path('profiles/<str:username>/avatar/delete/', views.delete_avatar, name='delete_avatar'),
    
    # Liste de tous les profils
    path('profiles/', views.list_profiles, name='list_profiles'),
    
    # ============================================
    # GESTION DU CHAT
    # ============================================
    
    # Messages d'une partie
    path('<int:game_id>/messages/', views.chat_messages, name='chat_messages'),
    
    # Envoyer un message ✅ CORRIGÉ
    path('<int:game_id>/messages/send/', views.send_chat_message, name='send_chat_message'),
    
    # ============================================
    # TEST DE CONNEXION
    # ============================================
    
    path('test/', views.test_connection, name='test_connection'),
]