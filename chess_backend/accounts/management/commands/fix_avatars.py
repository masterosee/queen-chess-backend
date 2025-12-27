from django.core.management.base import BaseCommand
from accounts.models import UserProfile

class Command(BaseCommand):
    help = 'Fix all avatar URLs in the database'

    def handle(self, *args, **options):
        self.stdout.write(self.style.WARNING('🔧 Starting avatar URL fix...'))
        
        profiles = UserProfile.objects.all()
        total = profiles.count()
        fixed = 0
        
        self.stdout.write(f"📊 Found {total} profiles to check")
        
        for profile in profiles:
            old_url = profile.avatar_url
            
            if old_url and ('media/media/' in old_url or (old_url.startswith('media/') and not old_url.startswith('/media/'))):
                # Nettoyer l'URL
                cleaned = old_url.replace('media/media/', '').replace('media/', '')
                
                # S'assurer qu'elle commence par /media/
                if not cleaned.startswith('/media/'):
                    new_url = f'/media/{cleaned}'
                else:
                    new_url = cleaned
                
                profile.avatar_url = new_url
                profile.save(update_fields=['avatar_url'])
                fixed += 1
                
                self.stdout.write(
                    self.style.SUCCESS(f"✓ {profile.user.username}: {old_url} → {new_url}")
                )
        
        self.stdout.write(self.style.SUCCESS(f"\n🎉 Fixed {fixed} out of {total} profiles!"))