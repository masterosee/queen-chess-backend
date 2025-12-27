from django.db import migrations

def fix_existing_avatars(apps, schema_editor):
    """
    Remplace TOUS les avatars invalides par l'URL ImgBB par défaut
    """
    PlayerProfile = apps.get_model('game', 'PlayerProfile')
    
    # Avatar par défaut (votre photo Tijo32)
    default_avatar = 'https://i.ibb.co/kRSMKQR/Tijo32.jpg'
    
    # 🔥 CORRIGER TOUS LES CAS POSSIBLES
    
    # 1. Avatars avec /media/
    media_profiles = PlayerProfile.objects.filter(
        avatar_url__isnull=False,
        avatar_url__contains='/media/'
    )
    media_count = media_profiles.count()
    if media_count > 0:
        media_profiles.update(avatar_url=default_avatar)
        print(f"✅ {media_count} avatars /media/ corrigés")
    
    # 2. Avatars NULL
    null_profiles = PlayerProfile.objects.filter(avatar_url__isnull=True)
    null_count = null_profiles.count()
    if null_count > 0:
        null_profiles.update(avatar_url=default_avatar)
        print(f"✅ {null_count} avatars NULL corrigés")
    
    # 3. Avatars vides (string vide '')
    empty_profiles = PlayerProfile.objects.filter(avatar_url='')
    empty_count = empty_profiles.count()
    if empty_count > 0:
        empty_profiles.update(avatar_url=default_avatar)
        print(f"✅ {empty_count} avatars vides corrigés")
    
    # 4. 🆕 FORCER LA MISE À JOUR DE TOUS LES PROFILS SANS URL VALIDE
    invalid_profiles = PlayerProfile.objects.exclude(
        avatar_url__startswith='https://i.ibb.co/'
    ).exclude(
        avatar_url__startswith='https://imgbb.com/'
    )
    invalid_count = invalid_profiles.count()
    if invalid_count > 0:
        invalid_profiles.update(avatar_url=default_avatar)
        print(f"✅ {invalid_count} avatars invalides corrigés")
    
    total = media_count + null_count + empty_count + invalid_count
    print(f"🎉 Migration terminée! Total: {total} profils corrigés")

class Migration(migrations.Migration):
    dependencies = [
        ('game', '0005_playerprofile_avatar_url'),
    ]
    
    operations = [
        migrations.RunPython(fix_existing_avatars),
    ]