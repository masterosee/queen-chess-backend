#!/bin/bash

pip install -r requirements.txt

cd chess_backend

python manage.py makemigrations
python manage.py migrate --noinput
python manage.py collectstatic --noinput

daphne -b 0.0.0.0 -p 8000 chess_backend.asgi:application