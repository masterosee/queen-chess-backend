#!/usr/bin/env bash
set -o errexit

echo "📦 Téléchargement Stockfish..."
wget -q https://github.com/official-stockfish/Stockfish/releases/download/sf_16.1/stockfish-ubuntu-x86-64-avx2.tar
tar -xf stockfish-ubuntu-x86-64-avx2.tar
mkdir -p bin
mv stockfish/stockfish-ubuntu-x86-64-avx2 bin/stockfish
chmod +x bin/stockfish
echo "✅ Stockfish installé dans bin/stockfish"

pip install --upgrade pip
pip install -r requirements.txt

cd chess_backend
python manage.py collectstatic --no-input
python manage.py migrate

echo "✅ Build terminé"