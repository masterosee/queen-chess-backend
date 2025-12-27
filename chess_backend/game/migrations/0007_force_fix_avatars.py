from django.db import migrations

def force_fix_all_avatars(apps, schema_editor):
    """
    FORCE la correction de TOUS les avatars - Migration 0007
    """
    PlayerProfile = apps.get_model('game', 'PlayerProfile')
    
    default_avatar = 'https://i.ibb.co/kRSMKQR/Tijo32.jpg'
    
    print("\n" + "="*60)
    print("🔥 MIGRATION 0007 - CORRECTION FORCÉE DES AVATARS")
    print("="*60)
    
    # Récupérer TOUS les profils
    all_profiles = PlayerProfile.objects.all()
    total_count = all_profiles.count()
    fixed_count = 0
    
    print(f"📊 {total_count} profils trouvés")
    
    for profile in all_profiles:
        # Vérifier si l'avatar est invalide
        needs_fix = False
        
        if not profile.avatar_url:
            needs_fix = True
            print(f"   ❌ {profile.username}: avatar_url est NULL")
        elif profile.avatar_url == '':
            needs_fix = True
            print(f"   ❌ {profile.username}: avatar_url est vide")
        elif '/media/' in profile.avatar_url:
            needs_fix = True
            print(f"   ❌ {profile.username}: contient /media/")
        elif not profile.avatar_url.startswith('https://i.ibb.co/'):
            needs_fix = True
            print(f"   ❌ {profile.username}: URL invalide ({profile.avatar_url})")
        
        if needs_fix:
            profile.avatar_url = default_avatar
            profile.save()
            fixed_count += 1
            print(f"   ✅ {profile.username}: corrigé!")
    
    print(f"\n{'='*60}")
    print(f"🎉 MIGRATION TERMINÉE!")
    print(f"   Total profils: {total_count}")
    print(f"   Profils corrigés: {fixed_count}")
    print(f"   Profils OK: {total_count - fixed_count}")
    print("="*60 + "\n")

class Migration(migrations.Migration):
    dependencies = [
        ('game', '0006_fix_avatar_url'),
    ]
    
    operations = [
        migrations.RunPython(force_fix_all_avatars),
    ]