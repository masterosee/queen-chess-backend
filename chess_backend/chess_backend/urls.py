# chess_backend/urls.py
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from create_admin import create_superuser_view, check_admin_exists  # ✅ Import temporaire

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/game/', include('game.urls')),
    
    # ⚠️ ROUTES TEMPORAIRES - À SUPPRIMER APRÈS CRÉATION DU SUPERUSER!
    path('create-superuser/', create_superuser_view, name='create_superuser'),
    path('check-admin/', check_admin_exists, name='check_admin'),
]

# ✅ Servir les fichiers MEDIA en développement (avatars)
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
    urlpatterns += static(settings.STATIC_URL, document_root=settings.STATIC_ROOT)
    