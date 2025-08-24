#!/bin/bash

# Script de déploiement pour Artisanat Sénégalais
set -e

# Configuration
PROJECT_NAME="artisanat-senegal"
DOCKER_COMPOSE_FILE="docker-compose.yml"
ENVIRONMENT=${1:-development}

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction pour afficher les messages
print_message() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Fonction pour vérifier les prérequis
check_prerequisites() {
    print_message "Vérification des prérequis..."
    
    # Vérifier Docker
    if ! command -v docker &> /dev/null; then
        print_error "Docker n'est pas installé"
        exit 1
    fi
    
    # Vérifier Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose n'est pas installé"
        exit 1
    fi
    
    # Vérifier que Docker est en cours d'exécution
    if ! docker info &> /dev/null; then
        print_error "Docker n'est pas en cours d'exécution"
        exit 1
    fi
    
    print_success "Prérequis vérifiés"
}

# Fonction pour créer les répertoires nécessaires
create_directories() {
    print_message "Création des répertoires nécessaires..."
    
    # Répertoires pour Nginx
    mkdir -p nginx/ssl
    mkdir -p nginx/logs
    
    # Répertoires pour Traefik
    mkdir -p traefik/certificates
    mkdir -p traefik/dynamic
    mkdir -p traefik/logs
    
    # Répertoires pour les logs
    mkdir -p logs/backend
    mkdir -p logs/frontend
    mkdir -p logs/nginx
    mkdir -p logs/traefik
    
    # Répertoires pour les médias et fichiers statiques
    mkdir -p media
    mkdir -p staticfiles
    
    print_success "Répertoires créés"
}

# Fonction pour générer les certificats SSL auto-signés
generate_ssl_certificates() {
    print_message "Génération des certificats SSL auto-signés..."
    
    # Certificat pour le site principal
    if [ ! -f "nginx/ssl/artisanat-senegal.crt" ]; then
        openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
            -keyout nginx/ssl/artisanat-senegal.key \
            -out nginx/ssl/artisanat-senegal.crt \
            -subj "/C=SN/ST=Dakar/L=Dakar/O=Artisanat Senegal/OU=IT/CN=artisanat-senegal.local"
        print_success "Certificat SSL principal généré"
    fi
    
    # Certificat par défaut
    if [ ! -f "nginx/ssl/default.crt" ]; then
        openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
            -keyout nginx/ssl/default.key \
            -out nginx/ssl/default.crt \
            -subj "/C=SN/ST=Dakar/L=Dakar/O=Artisanat Senegal/OU=IT/CN=localhost"
        print_success "Certificat SSL par défaut généré"
    fi
    
    # Chaîne de certificats (copie du certificat principal)
    cp nginx/ssl/artisanat-senegal.crt nginx/ssl/chain.crt
    print_success "Chaîne de certificats créée"
}

# Fonction pour configurer l'environnement
setup_environment() {
    print_message "Configuration de l'environnement: $ENVIRONMENT"
    
    if [ "$ENVIRONMENT" = "production" ]; then
        # Copier la configuration de production
        cp backend/artisanat_api/production_settings.py backend/artisanat_api/local_settings.py
        print_warning "Configuration de production activée"
    else
        # Copier la configuration de développement
        cp backend/artisanat_api/local_settings.py.example backend/artisanat_api/local_settings.py 2>/dev/null || true
        print_message "Configuration de développement activée"
    fi
    
    print_success "Environnement configuré"
}

# Fonction pour construire les images Docker
build_images() {
    print_message "Construction des images Docker..."
    
    # Construire l'image du backend
    print_message "Construction de l'image backend..."
    docker build -t artisanat-backend:latest ./backend
    
    # Construire l'image du frontend
    print_message "Construction de l'image frontend..."
    docker build -t artisanat-frontend:latest ./frontend
    
    print_success "Images Docker construites"
}

# Fonction pour démarrer les services
start_services() {
    print_message "Démarrage des services..."
    
    # Démarrer les services avec Docker Compose
    docker-compose -f $DOCKER_COMPOSE_FILE up -d
    
    print_success "Services démarrés"
}

# Fonction pour vérifier la santé des services
check_health() {
    print_message "Vérification de la santé des services..."
    
    # Attendre que les services soient prêts
    sleep 10
    
    # Vérifier le backend
    if curl -f http://localhost:8001/api/ >/dev/null 2>&1; then
        print_success "Backend opérationnel"
    else
        print_warning "Backend en cours de démarrage..."
    fi
    
    # Vérifier le frontend
    if curl -f http://localhost:8000/ >/dev/null 2>&1; then
        print_success "Frontend opérationnel"
    else
        print_warning "Frontend en cours de démarrage..."
    fi
    
    # Vérifier la base de données
    if docker exec artisanat_db pg_isready -U artisanat_user -d artisanat_senegal >/dev/null 2>&1; then
        print_success "Base de données opérationnelle"
    else
        print_warning "Base de données en cours de démarrage..."
    fi
    
    # Vérifier Redis
    if docker exec artisanat_redis redis-cli ping >/dev/null 2>&1; then
        print_success "Redis opérationnel"
    else
        print_warning "Redis en cours de démarrage..."
    fi
    
    print_success "Vérification de santé terminée"
}

# Fonction pour afficher les informations de connexion
show_connection_info() {
    print_message "Informations de connexion:"
    echo ""
    echo -e "${BLUE}🌐 Frontend:${NC} http://localhost:8000"
    echo -e "${BLUE}🔧 Backend API:${NC} http://localhost:8001/api/"
    echo -e "${BLUE}⚙️  Admin Django:${NC} http://localhost:8001/admin/"
    echo -e "${BLUE}📊 pgAdmin:${NC} http://localhost:5050"
    echo -e "${BLUE}🔴 Redis Commander:${NC} http://localhost:8081"
    echo -e "${BLUE}📧 MailHog:${NC} http://localhost:8025"
    echo -e "${BLUE}🔍 Elasticsearch:${NC} http://localhost:9200"
    echo -e "${BLUE}📈 Kibana:${NC} http://localhost:5601"
    echo -e "${BLUE}💾 MinIO:${NC} http://localhost:9000"
    echo -e "${BLUE}🎛️  Traefik Dashboard:${NC} http://localhost:8080"
    echo ""
    echo -e "${YELLOW}Identifiants par défaut:${NC}"
    echo -e "${BLUE}Admin Django:${NC} admin / admin123"
    echo -e "${BLUE}pgAdmin:${NC} admin@artisanat-senegal.com / admin_password"
    echo -e "${BLUE}MinIO:${NC} minioadmin / minioadmin123"
    echo ""
}

# Fonction pour arrêter les services
stop_services() {
    print_message "Arrêt des services..."
    
    docker-compose -f $DOCKER_COMPOSE_FILE down
    
    print_success "Services arrêtés"
}

# Fonction pour redémarrer les services
restart_services() {
    print_message "Redémarrage des services..."
    
    docker-compose -f $DOCKER_COMPOSE_FILE restart
    
    print_success "Services redémarrés"
}

# Fonction pour afficher les logs
show_logs() {
    local service=${1:-all}
    
    if [ "$service" = "all" ]; then
        print_message "Affichage des logs de tous les services..."
        docker-compose -f $DOCKER_COMPOSE_FILE logs -f
    else
        print_message "Affichage des logs du service: $service"
        docker-compose -f $DOCKER_COMPOSE_FILE logs -f $service
    fi
}

# Fonction pour nettoyer l'environnement
cleanup() {
    print_message "Nettoyage de l'environnement..."
    
    # Arrêter et supprimer les conteneurs
    docker-compose -f $DOCKER_COMPOSE_FILE down -v
    
    # Supprimer les images
    docker rmi artisanat-backend:latest artisanat-frontend:latest 2>/dev/null || true
    
    # Supprimer les volumes
    docker volume prune -f
    
    print_success "Environnement nettoyé"
}

# Fonction pour afficher l'aide
show_help() {
    echo "Script de déploiement pour Artisanat Sénégalais"
    echo ""
    echo "Usage: $0 [COMMANDE] [ENVIRONNEMENT]"
    echo ""
    echo "Commandes:"
    echo "  deploy     Déployer l'application (défaut)"
    echo "  start      Démarrer les services"
    echo "  stop       Arrêter les services"
    echo "  restart    Redémarrer les services"
    echo "  logs       Afficher les logs"
    echo "  health     Vérifier la santé des services"
    echo "  cleanup    Nettoyer l'environnement"
    echo "  help       Afficher cette aide"
    echo ""
    echo "Environnements:"
    echo "  development  Environnement de développement (défaut)"
    echo "  production   Environnement de production"
    echo ""
    echo "Exemples:"
    echo "  $0                    # Déployer en développement"
    echo "  $0 deploy production  # Déployer en production"
    echo "  $0 logs backend       # Afficher les logs du backend"
    echo "  $0 cleanup            # Nettoyer l'environnement"
}

# Fonction principale
main() {
    local command=${1:-deploy}
    local environment=${2:-development}
    
    case $command in
        "deploy")
            check_prerequisites
            create_directories
            generate_ssl_certificates
            setup_environment $environment
            build_images
            start_services
            check_health
            show_connection_info
            ;;
        "start")
            start_services
            ;;
        "stop")
            stop_services
            ;;
        "restart")
            restart_services
            ;;
        "logs")
            show_logs $2
            ;;
        "health")
            check_health
            ;;
        "cleanup")
            cleanup
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            print_error "Commande inconnue: $command"
            show_help
            exit 1
            ;;
    esac
}

# Exécuter la fonction principale
main "$@"

