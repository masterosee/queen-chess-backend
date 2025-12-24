#!/usr/bin/env bash
set -o errexit

pip install --upgrade pip
pip install -r requirements.txt

# RETIREZ la ligne "cd chess_backend" d'ici !

python manage.py collectstatic --no-input
python manage.py migrate