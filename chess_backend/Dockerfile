FROM python:3.11-slim

# Install Stockfish
RUN apt-get update && \
    apt-get install -y stockfish --no-install-recommends && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

RUN python manage.py collectstatic --noinput

EXPOSE 10000

CMD ["daphne", "-b", "0.0.0.0", "-p", "10000", "chess_backend.asgi:application"]