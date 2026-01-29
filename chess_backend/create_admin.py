"""
Vue pour créer un superuser sans accès Shell sur Render
À SUPPRIMER après utilisation pour des raisons de sécurité!
"""
from django.http import JsonResponse
from django.contrib.auth import get_user_model
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_http_methods
import os

@csrf_exempt
@require_http_methods(["GET", "POST"])
def create_superuser_view(request):
    """
    Endpoint sécurisé pour créer un superuser
    
    Usage:
    GET /create-superuser/?secret=TON_SECRET&username=admin&email=admin@example.com&password=MotDePasse123!
    
    ⚠️ IMPORTANT: Supprimer cette route après avoir créé le superuser!
    """
    
    # Vérification du secret
    secret = request.GET.get('secret') or request.POST.get('secret')
    expected_secret = os.environ.get('ADMIN_SECRET', 'CHANGE_ME_IN_ENV')
    
    if not secret or secret != expected_secret:
        return JsonResponse({
            'error': 'Unauthorized',
            'message': 'Invalid or missing secret'
        }, status=403)
    
    User = get_user_model()
    
    # Récupération des paramètres
    username = request.GET.get('username') or request.POST.get('username', 'admin')
    email = request.GET.get('email') or request.POST.get('email', 'admin@example.com')
    password = request.GET.get('password') or request.POST.get('password')
    
    if not password:
        return JsonResponse({
            'error': 'Missing password',
            'message': 'Please provide a password parameter'
        }, status=400)
    
    # Vérifier si l'utilisateur existe déjà
    if User.objects.filter(username=username).exists():
        return JsonResponse({
            'status': 'error',
            'message': f'User "{username}" already exists'
        }, status=400)
    
    if User.objects.filter(email=email).exists():
        return JsonResponse({
            'status': 'error',
            'message': f'Email "{email}" already in use'
        }, status=400)
    
    # Créer le superuser
    try:
        user = User.objects.create_superuser(
            username=username,
            email=email,
            password=password
        )
        
        return JsonResponse({
            'status': 'success',
            'message': f'✅ Superuser "{username}" created successfully!',
            'username': username,
            'email': email,
            'admin_url': '/admin/',
            'warning': '⚠️ IMPORTANT: Delete this endpoint (/create-superuser/) from urls.py and redeploy for security!'
        })
        
    except Exception as e:
        return JsonResponse({
            'status': 'error',
            'message': f'Error creating superuser: {str(e)}'
        }, status=500)


@csrf_exempt
def check_admin_exists(request):
    """
    Endpoint pour vérifier si un admin existe déjà
    """
    User = get_user_model()
    admin_count = User.objects.filter(is_superuser=True).count()
    
    return JsonResponse({
        'superuser_count': admin_count,
        'superusers_exist': admin_count > 0,
        'message': f'{admin_count} superuser(s) found in database'
    })
    