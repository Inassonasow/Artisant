# Dockerfile pour le backend Django Artisanat Sénégalais
FROM python:3.11-slim

# Définir les variables d'environnement
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV DJANGO_SETTINGS_MODULE=artisanat_api.local_settings

# Définir le répertoire de travail
WORKDIR /app

# Installer les dépendances système
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        libpq-dev \
        curl \
        git \
        gettext \
        libjpeg-dev \
        libpng-dev \
        libwebp-dev \
        libffi-dev \
        libssl-dev \
        libxml2-dev \
        libxslt1-dev \
        libgdal-dev \
        libgeos-dev \
        libproj-dev \
        gdal-bin \
        postgresql-client \
    && rm -rf /var/lib/apt/lists/*

# Installer les dépendances Python
COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir -r requirements.txt

# Copier le code source
COPY . .

# Créer les répertoires nécessaires
RUN mkdir -p /app/media /app/staticfiles /app/logs /app/tmp

# Créer un utilisateur non-root pour la sécurité
RUN groupadd -r django && useradd -r -g django django \
    && chown -R django:django /app

# Changer les permissions
RUN chmod +x /app/manage.py \
    && chown -R django:django /app

# Passer à l'utilisateur django
USER django

# Exposer le port
EXPOSE 8000

# Script de démarrage
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Point d'entrée
ENTRYPOINT ["docker-entrypoint.sh"]

# Commande par défaut
CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]

