from django.db import migrations

def fix_existing_avatars(apps, schema_editor):
    """
    Remplace tous les avatars /media/ par une URL ImgBB par défaut
    """
    PlayerProfile = apps.get_model('game', 'PlayerProfile')
    
    # ✅ IMPORTANT: Uploadez d'abord un avatar par défaut sur https://imgbb.com/upload
    # puis remplacez cette URL par la vôtre
    default_avatar = 'https://i.ibb.co/7XqwsLw/default-avatar.png'
    
    # Compter les profils à corriger
    media_count = PlayerProfile.objects.filter(
        avatar_url__isnull=False,
        avatar_url__contains='/media/'
    ).count()
    
    empty_count = (
        PlayerProfile.objects.filter(avatar_url__isnull=True).count() +
        PlayerProfile.objects.filter(avatar_url='').count()
    )
    
    print(f"\n🔄 Migration 0006:")
    print(f"   - {media_count} avatars /media/ à corriger")
    print(f"   - {empty_count} avatars vides à corriger")
    
    # Corriger les avatars avec /media/
    if media_count > 0:
        PlayerProfile.objects.filter(
            avatar_url__isnull=False,
            avatar_url__contains='/media/'
        ).update(avatar_url=default_avatar)
        print(f"   ✅ {media_count} avatars /media/ corrigés")
    
    # Corriger les avatars vides
    if empty_count > 0:
        PlayerProfile.objects.filter(
            avatar_url__isnull=True
        ).update(avatar_url=default_avatar)
        
        PlayerProfile.objects.filter(
            avatar_url=''
        ).update(avatar_url=default_avatar)
        print(f"   ✅ {empty_count} avatars vides corrigés")
    
    print(f"   🎉 Migration terminée!\n")

class Migration(migrations.Migration):
    dependencies = [
        ('game', '0005_playerprofile_avatar_url'),
    ]
    
    operations = [
        migrations.RunPython(fix_existing_avatars),
    ]