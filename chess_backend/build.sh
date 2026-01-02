#!/usr/bin/env bash
set -o errexit

echo "Installation Stockfish..."
wget -q https://github.com/official-stockfish/Stockfish/releases/download/sf_16/stockfish-ubuntu-x86-64-avx2.tar
tar -xf stockfish-ubuntu-x86-64-avx2.tar
mkdir -p bin
cp stockfish/stockfish-ubuntu-x86-64-avx2 bin/stockfish
chmod +x bin/stockfish
echo "Stockfish installe"

pip install --upgrade pip

echo "Installation dependances racine..."
if [ -f ../requirements.txt ]; then
    pip install -r ../requirements.txt
fi

echo "Installation dependances chess_backend..."
if [ -f requirements.txt ]; then
    pip install -r requirements.txt
fi

python manage.py collectstatic --no-input
python manage.py migrate

echo "Build termine"