#!/bin/bash

# Script de déploiement automatique pour Artisanat Sénégalais
set -e

# Configuration
PROJECT_NAME="artisanat-senegal"
REPO_URL="https://github.com/username/artisanat-senegal.git"
BRANCH="main"
DEPLOY_DIR="/var/www/artisanat-senegal"
BACKUP_DIR="/backups/artisanat-senegal"
LOG_FILE="/var/log/auto-deploy.log"

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Fonction pour afficher les messages
print_message() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] ✅ $1" >> "$LOG_FILE"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] ⚠️  $1" >> "$LOG_FILE"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] ❌ $1" >> "$LOG_FILE"
}

# Fonction pour afficher l'aide
show_help() {
    echo "Script de déploiement automatique pour Artisanat Sénégalais"
    echo ""
    echo "Usage: $0 [COMMANDE] [OPTIONS]"
    echo ""
    echo "Commandes:"
    echo "  deploy     Déployer l'application"
    echo "  rollback   Annuler le dernier déploiement"
    echo "  status     Afficher le statut du déploiement"
    echo "  logs       Afficher les logs de déploiement"
    echo "  help       Afficher cette aide"
    echo ""
    echo "Options:"
    echo "  -b, --branch BRANCH    Branche à déployer (défaut: main)"
    echo "  -f, --force            Forcer le déploiement"
    echo "  -n, --no-backup        Ne pas créer de backup"
    echo ""
    echo "Exemples:"
    echo "  $0 deploy"
    echo "  $0 deploy -b develop"
    echo "  $0 deploy -f"
    echo "  $0 rollback"
    echo "  $0 status"
}

# Fonction pour vérifier les prérequis
check_prerequisites() {
    print_message "Vérification des prérequis..."
    
    # Vérifier Git
    if ! command -v git &> /dev/null; then
        print_error "Git n'est pas installé"
        exit 1
    fi
    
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
    
    # Vérifier les permissions
    if [ ! -w "$DEPLOY_DIR" ]; then
        print_error "Pas de permissions d'écriture sur $DEPLOY_DIR"
        exit 1
    fi
    
    print_success "Prérequis vérifiés"
}

# Fonction pour créer un backup
create_backup() {
    print_message "Création d'un backup avant déploiement..."
    
    local backup_name="pre_deploy_$(date +%Y%m%d_%H%M%S)"
    local backup_path="$BACKUP_DIR/$backup_name"
    
    mkdir -p "$backup_path"
    
    # Sauvegarder le code actuel
    if [ -d "$DEPLOY_DIR" ]; then
        tar --exclude='node_modules' \
            --exclude='venv' \
            --exclude='.git' \
            --exclude='*.pyc' \
            --exclude='__pycache__' \
            --exclude='.DS_Store' \
            --exclude='*.log' \
            -czf "$backup_path/code.tar.gz" -C "$DEPLOY_DIR" .
        
        print_success "Code sauvegardé: $backup_path/code.tar.gz"
    fi
    
    # Sauvegarder la base de données
    if [ -f "$DEPLOY_DIR/backend/db.sqlite3" ]; then
        cp "$DEPLOY_DIR/backend/db.sqlite3" "$backup_path/"
        print_success "Base de données sauvegardée"
    fi
    
    # Sauvegarder les médias
    if [ -d "$DEPLOY_DIR/media" ]; then
        tar -czf "$backup_path/media.tar.gz" -C "$DEPLOY_DIR" media/
        print_success "Médias sauvegardés"
    fi
    
    # Créer un fichier de métadonnées
    cat > "$backup_path/metadata.json" << EOF
{
    "backup_type": "pre_deploy",
    "backup_date": "$(date -Iseconds)",
    "deploy_branch": "$BRANCH",
    "deploy_commit": "$(cd "$DEPLOY_DIR" && git rev-parse HEAD 2>/dev/null || echo 'unknown')"
}
EOF
    
    print_success "Backup créé: $backup_path"
}

# Fonction pour cloner/mettre à jour le repository
update_repository() {
    print_message "Mise à jour du repository..."
    
    if [ ! -d "$DEPLOY_DIR/.git" ]; then
        print_message "Clonage du repository..."
        git clone -b "$BRANCH" "$REPO_URL" "$DEPLOY_DIR"
    else
        print_message "Mise à jour du repository..."
        cd "$DEPLOY_DIR"
        git fetch origin
        git reset --hard "origin/$BRANCH"
        git clean -fd
    fi
    
    print_success "Repository mis à jour"
}

# Fonction pour construire l'application
build_application() {
    print_message "Construction de l'application..."
    
    cd "$DEPLOY_DIR"
    
    # Construire le backend
    print_message "Construction du backend..."
    cd backend
    
    # Créer l'environnement virtuel si nécessaire
    if [ ! -d "venv" ]; then
        python3 -m venv venv
    fi
    
    # Activer l'environnement virtuel
    source venv/bin/activate
    
    # Installer les dépendances
    pip install -r requirements.txt
    
    # Appliquer les migrations
    python manage.py migrate --noinput
    
    # Collecter les fichiers statiques
    python manage.py collectstatic --noinput
    
    cd ..
    
    # Construire le frontend
    print_message "Construction du frontend..."
    cd frontend
    
    # Installer les dépendances
    npm ci --only=production
    
    # Construire l'application
    npm run build
    
    cd ..
    
    print_success "Application construite"
}

# Fonction pour déployer avec Docker
deploy_docker() {
    print_message "Déploiement avec Docker..."
    
    cd "$DEPLOY_DIR"
    
    # Arrêter les services existants
    if [ -f "docker-compose.yml" ]; then
        print_message "Arrêt des services existants..."
        docker-compose down
    fi
    
    # Construire les nouvelles images
    print_message "Construction des images Docker..."
    docker-compose build --no-cache
    
    # Démarrer les services
    print_message "Démarrage des services..."
    docker-compose up -d
    
    # Attendre que les services soient prêts
    print_message "Attente du démarrage des services..."
    sleep 30
    
    # Vérifier la santé des services
    print_message "Vérification de la santé des services..."
    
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
    
    print_success "Déploiement Docker terminé"
}

# Fonction pour déployer sans Docker
deploy_local() {
    print_message "Déploiement local..."
    
    cd "$DEPLOY_DIR"
    
    # Arrêter les services existants
    print_message "Arrêt des services existants..."
    pkill -f "python manage.py runserver" || true
    pkill -f "npm run dev" || true
    
    # Démarrer le backend
    print_message "Démarrage du backend..."
    cd backend
    source venv/bin/activate
    nohup python manage.py runserver 0.0.0.0:8001 > ../logs/backend.log 2>&1 &
    cd ..
    
    # Démarrer le frontend
    print_message "Démarrage du frontend..."
    cd frontend
    nohup npm run dev > ../logs/frontend.log 2>&1 &
    cd ..
    
    # Attendre que les services soient prêts
    print_message "Attente du démarrage des services..."
    sleep 10
    
    print_success "Déploiement local terminé"
}

# Fonction pour effectuer le déploiement
perform_deploy() {
    local force_deploy=false
    local no_backup=false
    
    # Parser les options
    while [[ $# -gt 0 ]]; do
        case $1 in
            -b|--branch)
                BRANCH="$2"
                shift 2
                ;;
            -f|--force)
                force_deploy=true
                shift
                ;;
            -n|--no-backup)
                no_backup=true
                shift
                ;;
            *)
                shift
                ;;
        esac
    done
    
    print_message "Début du déploiement automatique..."
    print_message "Branche: $BRANCH"
    print_message "Répertoire: $DEPLOY_DIR"
    
    # Vérifier les prérequis
    check_prerequisites
    
    # Créer un backup si demandé
    if [ "$no_backup" = false ]; then
        create_backup
    fi
    
    # Mettre à jour le repository
    update_repository
    
    # Construire l'application
    build_application
    
    # Déployer selon la méthode disponible
    if [ -f "$DEPLOY_DIR/docker-compose.yml" ]; then
        deploy_docker
    else
        deploy_local
    fi
    
    # Enregistrer le déploiement
    echo "$(date -Iseconds) - Déploiement réussi - Branche: $BRANCH" >> "$DEPLOY_DIR/deploy.log"
    
    print_success "Déploiement terminé avec succès!"
}

# Fonction pour annuler le déploiement
rollback_deployment() {
    print_message "Annulation du dernier déploiement..."
    
    # Trouver le dernier backup
    local latest_backup=$(find "$BACKUP_DIR" -name "pre_deploy_*" -type d | sort -r | head -1)
    
    if [ -z "$latest_backup" ]; then
        print_error "Aucun backup trouvé pour l'annulation"
        exit 1
    fi
    
    print_message "Backup trouvé: $latest_backup"
    
    # Demander confirmation
    read -p "Êtes-vous sûr de vouloir annuler le déploiement? (y/N): " -n 1 -r
    echo ""
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_message "Annulation annulée"
        exit 0
    fi
    
    # Arrêter les services
    if [ -f "$DEPLOY_DIR/docker-compose.yml" ]; then
        cd "$DEPLOY_DIR"
        docker-compose down
    else
        pkill -f "python manage.py runserver" || true
        pkill -f "npm run dev" || true
    fi
    
    # Restaurer le code
    if [ -f "$latest_backup/code.tar.gz" ]; then
        print_message "Restauration du code..."
        rm -rf "$DEPLOY_DIR"/*
        tar -xzf "$latest_backup/code.tar.gz" -C "$DEPLOY_DIR"
    fi
    
    # Restaurer la base de données
    if [ -f "$latest_backup/db.sqlite3" ]; then
        print_message "Restauration de la base de données..."
        cp "$latest_backup/db.sqlite3" "$DEPLOY_DIR/backend/"
    fi
    
    # Restaurer les médias
    if [ -f "$latest_backup/media.tar.gz" ]; then
        print_message "Restauration des médias..."
        tar -xzf "$latest_backup/media.tar.gz" -C "$DEPLOY_DIR"
    fi
    
    # Redémarrer les services
    if [ -f "$DEPLOY_DIR/docker-compose.yml" ]; then
        cd "$DEPLOY_DIR"
        docker-compose up -d
    else
        cd "$DEPLOY_DIR/backend"
        source venv/bin/activate
        nohup python manage.py runserver 0.0.0.0:8001 > ../logs/backend.log 2>&1 &
        cd ../frontend
        nohup npm run dev > ../logs/frontend.log 2>&1 &
    fi
    
    print_success "Déploiement annulé avec succès"
}

# Fonction pour afficher le statut
show_status() {
    print_message "Statut du déploiement:"
    echo ""
    
    if [ -d "$DEPLOY_DIR" ]; then
        echo -e "${BLUE}📁 Répertoire de déploiement:${NC} $DEPLOY_DIR"
        
        if [ -d "$DEPLOY_DIR/.git" ]; then
            cd "$DEPLOY_DIR"
            local current_branch=$(git branch --show-current)
            local current_commit=$(git rev-parse --short HEAD)
            local last_commit=$(git log -1 --format="%h - %s - %an - %ar")
            
            echo -e "${BLUE}🌿 Branche actuelle:${NC} $current_branch"
            echo -e "${BLUE}🔗 Commit actuel:${NC} $current_commit"
            echo -e "${BLUE}📝 Dernier commit:${NC} $last_commit"
        fi
        
        # Vérifier les services
        echo ""
        echo -e "${BLUE}🔍 Statut des services:${NC}"
        
        if [ -f "docker-compose.yml" ]; then
            cd "$DEPLOY_DIR"
            docker-compose ps
        else
            echo "  Backend: $(pgrep -f 'python manage.py runserver' >/dev/null && echo '✅ Actif' || echo '❌ Inactif')"
            echo "  Frontend: $(pgrep -f 'npm run dev' >/dev/null && echo '✅ Actif' || echo '❌ Inactif')"
        fi
        
        # Afficher les logs récents
        if [ -f "deploy.log" ]; then
            echo ""
            echo -e "${BLUE}📋 Derniers déploiements:${NC}"
            tail -5 deploy.log
        fi
    else
        echo -e "${YELLOW}⚠️  Répertoire de déploiement non trouvé${NC}"
    fi
}

# Fonction pour afficher les logs
show_logs() {
    print_message "Logs de déploiement:"
    echo ""
    
    if [ -f "$LOG_FILE" ]; then
        tail -50 "$LOG_FILE"
    else
        echo "Aucun log trouvé"
    fi
}

# Fonction principale
main() {
    local command=${1:-help}
    
    case $command in
        "deploy")
            perform_deploy "${@:2}"
            ;;
        "rollback")
            rollback_deployment
            ;;
        "status")
            show_status
            ;;
        "logs")
            show_logs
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

