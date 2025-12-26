from django.db import migrations, models

class Migration(migrations.Migration):
    dependencies = [
        ('game', '0005_playerprofile_avatar_url'),
    ]

    operations = [
        migrations.RunSQL(
            """
            ALTER TABLE game_playerprofile 
            ADD COLUMN IF NOT EXISTS avatar_url VARCHAR(500);
            """,
            reverse_sql=migrations.RunSQL.noop
        ),
    ]
