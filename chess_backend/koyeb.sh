#!/bin/bash

pip install -r requirements.txt
python manage.py collectstatic --noinput
python manage.py migrate --noinput
daphne -b 0.0.0.0 -p 8000 chess_backend.asgi:application

