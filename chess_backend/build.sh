#!/usr/bin/env bash
set -o errexit

echo "🚀 Début du build..."

# Installation de Stockfish
echo "♟️ Installation Stockfish..."
wget -q https://github.com/official-stockfish/Stockfish/releases/download/sf_16/stockfish-ubuntu-x86-64-avx2.tar
tar -xf stockfish-ubuntu-x86-64-avx2.tar
mkdir -p bin
cp stockfish/stockfish-ubuntu-x86-64-avx2 bin/stockfish
chmod +x bin/stockfish
echo "✅ Stockfish installé"

# Upgrade pip
echo "📦 Upgrade pip..."
pip install --upgrade pip

# Installation des dépendances
echo "📦 Installation des dépendances..."
pip install -r requirements.txt

# Migrations Django
echo "🗄️ Migrations Django..."
python manage.py migrate --noinput
python manage.py collectstatic --noinput

echo "✅ Build terminé avec succès!"