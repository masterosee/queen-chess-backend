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
pip install -r requirements.txt

python manage.py collectstatic --no-input
python manage.py migrate

echo "Build termine"