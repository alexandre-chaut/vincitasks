# --- Étape build ---
FROM python:3.12-slim AS build

WORKDIR /build

COPY requirements.txt .

RUN pip install --no-cache-dir --prefix=/install -r requirements.txt && \
    pip install --no-cache-dir --prefix=/install --upgrade "setuptools>=78.1.1"


# --- Image finale ---
FROM python:3.12-slim

ARG APP_VERSION=dev

ENV APP_VERSION=${APP_VERSION} \
    VINCITASKS_DB=/tmp/vincitasks.db \
    PYTHONUNBUFFERED=1

# Mise à jour des paquets Debian
# Cette étape utilise root uniquement pendant le build
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Création de l'utilisateur non privilégié
RUN useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin appuser

# Copie des dépendances Python
COPY --from=build /install /usr/local

WORKDIR /app

COPY . .

# L'application sera exécutée sans privilèges root
USER 10001

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health', timeout=2)" || exit 1

CMD ["gunicorn", "-b", "0.0.0.0:8000", "wsgi:app"]