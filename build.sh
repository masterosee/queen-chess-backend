#!/usr/bin/env bash
set -o errexit

echo "📦 Installation Stockfish..."
apt-get update -qq
apt-get install -y stockfish --no-install-recommends
stockfish --version || echo "Stockfish installé"

pip install --upgrade pip
pip install -r requirements.txt

cd chess_backend
python manage.py collectstatic --no-input
python manage.py migrate

echo "✅ Build terminé"