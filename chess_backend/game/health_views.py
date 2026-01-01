from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt

@csrf_exempt
def health_check(request):
    """Endpoint de santé pour Render"""
    return JsonResponse({
        'status': 'ok',
        'service': 'queenchessmaster',
        'stockfish': 'available'
    })