# chess_backend/urls.py - VERSION FUSIONNÉE
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static

# ✅ Superuser temporaire (routes existantes)
from create_admin import create_superuser_view, check_admin_exists

urlpatterns = [
    path('admin/', admin.site.urls),

    # ═══════════════════════════════════════════════════════════════
    # ROUTES DU JEU
    # ═══════════════════════════════════════════════════════════════
    path('api/game/', include('game.urls')),

    # ═══════════════════════════════════════════════════════════════
    # AUTHENTIFICATION + PAIEMENTS (NOUVEAU - INCLUT TOUT)
    # ═══════════════════════════════════════════════════════════════
    # ✅ Ceci inclut automatiquement:
    #    - /api/auth/register/          (inscription)
    #    - /api/auth/login/             (connexion custom avec infos profil)
    #    - /api/auth/token/             (JWT standard - alternative)
    #    - /api/auth/token/refresh/     (refresh token)
    #    - /api/auth/me/                (infos utilisateur)
    #    - /api/auth/payments/initiate/ (initier paiement)
    #    - /api/auth/payments/history/  (historique)
    #    - /api/auth/webhooks/...       (webhooks Natcash/Moncash/Stripe)
    path('api/auth/', include('accounts.urls')),

    # ═══════════════════════════════════════════════════════════════
    # ROUTES TEMPORAIRES POUR SUPERUSER (à garder si nécessaire)
    # ═══════════════════════════════════════════════════════════════
    path('create-superuser/', create_superuser_view, name='create_superuser'),
    path('check-admin/', check_admin_exists, name='check_admin'),
]

# ═══════════════════════════════════════════════════════════════
# FICHIERS MEDIA ET STATIC (développement)
# ═══════════════════════════════════════════════════════════════
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
    urlpatterns += static(settings.STATIC_URL, document_root=settings.STATIC_ROOT)


# ═══════════════════════════════════════════════════════════════
# 📝 NOTES DE MIGRATION:
# ═══════════════════════════════════════════════════════════════
# 
# ✅ AVANT (anciennes routes individuelles - maintenant dans accounts/urls.py):
#    path('api/auth/register/', RegisterView.as_view())
#    path('api/auth/login/', TokenObtainPairView.as_view())
#    path('api/auth/refresh/', TokenRefreshView.as_view())
#
# ✅ MAINTENANT (toutes les routes via include):
#    path('api/auth/', include('accounts.urls'))
#
# 💡 DIFFÉRENCES IMPORTANTES:
#    - /api/auth/login/ → Maintenant custom view (retourne infos profil)
#    - /api/auth/token/ → JWT standard (si vous préférez l'ancien comportement)
#    - /api/auth/token/refresh/ → Nouveau chemin pour refresh (avant: /api/auth/refresh/)
#
# ⚠️ MIGRATION FLUTTER:
#    Si votre app Flutter utilisait /api/auth/refresh/, changez pour:
#    - /api/auth/token/refresh/  (nouveau chemin)
# ═══════════════════════════════════════════════════════════════