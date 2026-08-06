FROM python:3.11-slim

WORKDIR /app

# System deps needed by torch/pillow/psycopg2
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

EXPOSE 8000

# Render (and most PaaS platforms) assign a dynamic port via the PORT
# env var and expect the app to bind to it - defaulting to 8000 for
# local/docker-compose use where PORT isn't set. Using shell form (not
# exec array) so ${PORT} actually gets expanded at container start.
# --reload is dropped here since it's a dev-only convenience (enables
# file-watching) that adds overhead and isn't meaningful in a built,
# deployed image.
CMD uvicorn main:app --host 0.0.0.0 --port ${PORT:-8000}