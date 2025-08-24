#!/bin/bash

# Script d'entrée Docker pour le backend Django
set -e

# Fonction pour afficher les messages
print_message() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $1"
}

# Fonction pour attendre que la base de données soit prête
wait_for_db() {
    print_message "Attente de la base de données..."
    
    # Vérifier si PostgreSQL est disponible
    if command -v pg_isready >/dev/null 2>&1; then
        until pg_isready -h $DB_HOST -p $DB_PORT -U $DB_USER; do
            print_message "Base de données non prête, attente..."
            sleep 2
        done
        print_message "Base de données prête!"
    else
        print_message "pg_isready non disponible, attente de 10 secondes..."
        sleep 10
    fi
}

# Fonction pour attendre que Redis soit prêt
wait_for_redis() {
    print_message "Attente de Redis..."
    
    if command -v redis-cli >/dev/null 2>&1; then
        until redis-cli -h $REDIS_HOST -p $REDIS_PORT ping >/dev/null 2>&1; do
            print_message "Redis non prêt, attente..."
            sleep 2
        done
        print_message "Redis prêt!"
    else
        print_message "redis-cli non disponible, attente de 5 secondes..."
        sleep 5
    fi
}

# Fonction pour appliquer les migrations
apply_migrations() {
    print_message "Application des migrations..."
    python manage.py migrate --noinput
    print_message "Migrations appliquées avec succès!"
}

# Fonction pour collecter les fichiers statiques
collect_static() {
    print_message "Collecte des fichiers statiques..."
    python manage.py collectstatic --noinput
    print_message "Fichiers statiques collectés!"
}

# Fonction pour charger les fixtures
load_fixtures() {
    print_message "Chargement des fixtures..."
    
    # Vérifier si des fixtures existent
    if [ -d "fixtures" ] && [ "$(ls -A fixtures)" ]; then
        for fixture in fixtures/*.json; do
            if [ -f "$fixture" ]; then
                print_message "Chargement de $fixture..."
                python manage.py loaddata "$fixture" || print_message "Erreur lors du chargement de $fixture"
            fi
        done
        print_message "Fixtures chargées!"
    else
        print_message "Aucune fixture trouvée, création d'un superuser par défaut..."
        create_superuser
    fi
}

# Fonction pour créer un superuser par défaut
create_superuser() {
    print_message "Création d'un superuser par défaut..."
    
    # Vérifier si un superuser existe déjà
    if python manage.py shell -c "from django.contrib.auth.models import User; print(User.objects.filter(is_superuser=True).exists())" 2>/dev/null | grep -q "True"; then
        print_message "Superuser existe déjà!"
        return
    fi
    
    # Créer un superuser par défaut
    python manage.py shell -c "
from django.contrib.auth.models import User
if not User.objects.filter(username='admin').exists():
    User.objects.create_superuser('admin', 'admin@artisanat-senegal.com', 'admin123')
    print('Superuser créé: admin/admin123')
else:
    print('Superuser admin existe déjà')
" 2>/dev/null || print_message "Erreur lors de la création du superuser"
}

# Fonction pour vérifier la configuration
check_config() {
    print_message "Vérification de la configuration..."
    
    # Vérifier les variables d'environnement
    if [ -z "$DJANGO_SECRET_KEY" ]; then
        print_message "ATTENTION: DJANGO_SECRET_KEY non définie!"
    fi
    
    if [ -z "$DATABASE_URL" ] && [ -z "$DB_HOST" ]; then
        print_message "ATTENTION: Configuration de base de données manquante!"
    fi
    
    # Vérifier la connectivité à la base de données
    if command -v python >/dev/null 2>&1; then
        python manage.py check --deploy 2>/dev/null || print_message "ATTENTION: Problèmes de configuration détectés!"
    fi
}

# Fonction pour démarrer les services
start_services() {
    print_message "Démarrage des services..."
    
    # Démarrer le serveur de développement
    if [ "$1" = "runserver" ]; then
        print_message "Démarrage du serveur de développement..."
        exec python manage.py runserver 0.0.0.0:8000
    elif [ "$1" = "gunicorn" ]; then
        print_message "Démarrage de Gunicorn..."
        exec gunicorn artisanat_api.wsgi:application --bind 0.0.0.0:8000 --workers 4 --worker-class gevent
    elif [ "$1" = "celery" ]; then
        print_message "Démarrage de Celery..."
        exec celery -A artisanat_api worker --loglevel=info
    elif [ "$1" = "celery-beat" ]; then
        print_message "Démarrage de Celery Beat..."
        exec celery -A artisanat_api beat --loglevel=info
    else
        print_message "Commande non reconnue: $1"
        print_message "Commandes disponibles: runserver, gunicorn, celery, celery-beat"
        exit 1
    fi
}

# Fonction principale
main() {
    print_message "Démarrage du backend Django Artisanat Sénégalais..."
    
    # Vérifier la configuration
    check_config
    
    # Attendre que les services soient prêts
    if [ -n "$DB_HOST" ]; then
        wait_for_db
    fi
    
    if [ -n "$REDIS_HOST" ]; then
        wait_for_redis
    fi
    
    # Appliquer les migrations
    apply_migrations
    
    # Collecter les fichiers statiques
    collect_static
    
    # Charger les fixtures
    load_fixtures
    
    # Démarrer les services
    if [ $# -eq 0 ]; then
        start_services "runserver"
    else
        start_services "$1"
    fi
}

# Exécuter la fonction principale
main "$@"

