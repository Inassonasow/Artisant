#!/bin/bash

# Script de déploiement automatique avec cron
# Usage: ./auto-deploy-cron.sh [branch] [force] [skip-backup]

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
LOG_DIR="$PROJECT_DIR/logs"
BACKUP_DIR="$PROJECT_DIR/backups"
CONFIG_FILE="$PROJECT_DIR/.env"
LOCK_FILE="$PROJECT_DIR/.deploy.lock"

# Couleurs pour les logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction de logging
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    case "$level" in
        "INFO")
            echo -e "${BLUE}[$timestamp] INFO:${NC} $message"
            ;;
        "SUCCESS")
            echo -e "${GREEN}[$timestamp] SUCCESS:${NC} $message"
            ;;
        "WARNING")
            echo -e "${YELLOW}[$timestamp] WARNING:${NC} $message"
            ;;
        "ERROR")
            echo -e "${RED}[$timestamp] ERROR:${NC} $message"
            ;;
    esac
    
    # Écrire dans le fichier de log
    echo "[$timestamp] $level: $message" >> "$LOG_DIR/auto-deploy.log"
}

# Fonction pour vérifier les prérequis
check_prerequisites() {
    log "INFO" "Vérification des prérequis..."
    
    # Vérifier si le script est déjà en cours d'exécution
    if [[ -f "$LOCK_FILE" ]]; then
        local pid=$(cat "$LOCK_FILE")
        if ps -p "$pid" > /dev/null 2>&1; then
            log "ERROR" "Déploiement déjà en cours (PID: $pid)"
            exit 1
        else
            log "WARNING" "Fichier de verrouillage orphelin, suppression..."
            rm -f "$LOCK_FILE"
        fi
    fi
    
    # Créer le fichier de verrouillage
    echo $$ > "$LOCK_FILE"
    
    # Vérifier les commandes nécessaires
    local commands=("git" "docker" "docker-compose")
    for cmd in "${commands[@]}"; do
        if ! command -v "$cmd" > /dev/null 2>&1; then
            log "ERROR" "Commande '$cmd' non trouvée"
            exit 1
        fi
    done
    
    # Vérifier que nous sommes dans le bon répertoire
    if [[ ! -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        log "ERROR" "Répertoire de projet invalide"
        exit 1
    fi
    
    log "SUCCESS" "Prérequis vérifiés"
}

# Fonction pour créer une sauvegarde
create_backup() {
    local skip_backup="$1"
    
    if [[ "$skip_backup" == "true" ]]; then
        log "INFO" "Sauvegarde ignorée (--skip-backup)"
        return 0
    fi
    
    log "INFO" "Création d'une sauvegarde pré-déploiement..."
    
    # Créer le répertoire de sauvegarde
    local backup_name="pre-deploy-$(date +%Y%m%d-%H%M%S)"
    local backup_path="$BACKUP_DIR/$backup_name"
    mkdir -p "$backup_path"
    
    # Sauvegarder la base de données
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        docker-compose exec -T db pg_dump -U postgres artisanat > "$backup_path/database.sql" 2>/dev/null || \
        log "WARNING" "Impossible de sauvegarder la base de données"
    fi
    
    # Sauvegarder les fichiers média
    if [[ -d "$PROJECT_DIR/backend/media" ]]; then
        cp -r "$PROJECT_DIR/backend/media" "$backup_path/"
    fi
    
    # Sauvegarder les fichiers statiques
    if [[ -d "$PROJECT_DIR/backend/static" ]]; then
        cp -r "$PROJECT_DIR/backend/static" "$backup_path/"
    fi
    
    # Créer un fichier de métadonnées
    cat > "$backup_path/metadata.json" << EOF
{
    "backup_date": "$(date -Iseconds)",
    "backup_type": "pre-deploy",
    "git_commit": "$(git rev-parse HEAD 2>/dev/null || echo 'unknown')",
    "git_branch": "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'unknown')",
    "deployment_script": "$(basename "$0")"
}
EOF
    
    log "SUCCESS" "Sauvegarde créée: $backup_path"
}

# Fonction pour mettre à jour le dépôt
update_repository() {
    local branch="$1"
    local force="$2"
    
    log "INFO" "Mise à jour du dépôt Git..."
    
    # Sauvegarder les modifications locales
    if [[ "$force" != "true" ]] && ! git diff-index --quiet HEAD --; then
        log "WARNING" "Modifications locales détectées"
        git stash push -m "Auto-stash before deployment $(date +%Y%m%d-%H%M%S)"
    fi
    
    # Récupérer les dernières modifications
    git fetch origin
    
    # Vérifier si la branche existe
    if ! git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
        log "ERROR" "Branche '$branch' non trouvée sur origin"
        exit 1
    fi
    
    # Basculer sur la branche
    git checkout "$branch"
    git pull origin "$branch"
    
    log "SUCCESS" "Dépôt mis à jour vers $branch"
}

# Fonction pour construire l'application
build_application() {
    log "INFO" "Construction de l'application..."
    
    # Construire le backend
    if [[ -f "$PROJECT_DIR/backend/requirements.txt" ]]; then
        log "INFO" "Installation des dépendances Python..."
        cd "$PROJECT_DIR/backend"
        pip install -r requirements.txt
    fi
    
    # Construire le frontend
    if [[ -f "$PROJECT_DIR/frontend/package.json" ]]; then
        log "INFO" "Installation des dépendances Node.js..."
        cd "$PROJECT_DIR/frontend"
        npm install
        
        log "INFO" "Construction du frontend..."
        npm run build
    fi
    
    log "SUCCESS" "Application construite"
}

# Fonction pour déployer avec Docker
deploy_docker() {
    log "INFO" "Déploiement avec Docker Compose..."
    
    cd "$PROJECT_DIR"
    
    # Arrêter les services existants
    log "INFO" "Arrêt des services existants..."
    docker-compose down --remove-orphans
    
    # Reconstruire les images
    log "INFO" "Reconstruction des images Docker..."
    docker-compose build --no-cache
    
    # Démarrer les services
    log "INFO" "Démarrage des services..."
    docker-compose up -d
    
    # Attendre que les services soient prêts
    log "INFO" "Attente du démarrage des services..."
    sleep 30
    
    # Vérifier la santé des services
    if ! docker-compose ps | grep -q "Up"; then
        log "ERROR" "Échec du démarrage des services"
        docker-compose logs
        exit 1
    fi
    
    log "SUCCESS" "Déploiement Docker terminé"
}

# Fonction pour déployer en local
deploy_local() {
    log "INFO" "Déploiement local..."
    
    # Arrêter les services existants
    if [[ -f "$PROJECT_DIR/dev-setup.sh" ]]; then
        log "INFO" "Arrêt des services de développement..."
        bash "$PROJECT_DIR/dev-setup.sh" stop
    fi
    
    # Démarrer les services
    if [[ -f "$PROJECT_DIR/dev-setup.sh" ]]; then
        log "INFO" "Démarrage des services de développement..."
        bash "$PROJECT_DIR/dev-setup.sh" start
    fi
    
    log "SUCCESS" "Déploiement local terminé"
}

# Fonction pour effectuer un rollback
rollback_deployment() {
    log "WARNING" "Rollback du déploiement..."
    
    # Trouver la dernière sauvegarde
    local latest_backup=$(find "$BACKUP_DIR" -name "pre-deploy-*" -type d | sort | tail -1)
    
    if [[ -z "$latest_backup" ]]; then
        log "ERROR" "Aucune sauvegarde trouvée pour le rollback"
        return 1
    fi
    
    log "INFO" "Restauration depuis: $latest_backup"
    
    # Restaurer la base de données
    if [[ -f "$latest_backup/database.sql" ]]; then
        if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
            docker-compose exec -T db psql -U postgres artisanat < "$latest_backup/database.sql" || \
            log "WARNING" "Impossible de restaurer la base de données"
        fi
    fi
    
    # Restaurer les fichiers média
    if [[ -d "$latest_backup/media" ]]; then
        rm -rf "$PROJECT_DIR/backend/media"
        cp -r "$latest_backup/media" "$PROJECT_DIR/backend/"
    fi
    
    # Restaurer les fichiers statiques
    if [[ -d "$latest_backup/static" ]]; then
        rm -rf "$PROJECT_DIR/backend/static"
        cp -r "$latest_backup/static" "$PROJECT_DIR/backend/"
    fi
    
    # Redémarrer les services
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        docker-compose restart
    elif [[ -f "$PROJECT_DIR/dev-setup.sh" ]]; then
        bash "$PROJECT_DIR/dev-setup.sh" restart
    fi
    
    log "SUCCESS" "Rollback terminé"
}

# Fonction pour vérifier la santé de l'application
check_health() {
    log "INFO" "Vérification de la santé de l'application..."
    
    local health_checks=(
        "http://localhost:8000/api/categories/"
        "http://localhost:3000/"
    )
    
    local failed_checks=0
    
    for url in "${health_checks[@]}"; do
        if curl -f -s "$url" > /dev/null 2>&1; then
            log "SUCCESS" "✓ $url"
        else
            log "ERROR" "✗ $url"
            ((failed_checks++))
        fi
    done
    
    if [[ $failed_checks -eq 0 ]]; then
        log "SUCCESS" "Tous les contrôles de santé ont réussi"
        return 0
    else
        log "ERROR" "$failed_checks contrôle(s) de santé ont échoué"
        return 1
    fi
}

# Fonction pour nettoyer
cleanup() {
    log "INFO" "Nettoyage..."
    
    # Supprimer le fichier de verrouillage
    rm -f "$LOCK_FILE"
    
    # Nettoyer les anciens logs
    find "$LOG_DIR" -name "*.log" -mtime +30 -delete 2>/dev/null || true
    
    # Nettoyer les anciennes sauvegardes (garder les 10 plus récentes)
    if [[ -d "$BACKUP_DIR" ]]; then
        cd "$BACKUP_DIR"
        ls -t | grep "pre-deploy-" | tail -n +11 | xargs -r rm -rf
    fi
    
    log "SUCCESS" "Nettoyage terminé"
}

# Fonction pour afficher l'aide
show_help() {
    cat << EOF
Usage: $0 [OPTIONS] [BRANCH]

Options:
    -h, --help          Afficher cette aide
    -f, --force         Forcer le déploiement même avec des modifications locales
    -s, --skip-backup   Ignorer la sauvegarde pré-déploiement
    -r, --rollback      Effectuer un rollback vers la dernière sauvegarde
    --status            Afficher le statut des services
    --logs              Afficher les logs des services

Arguments:
    BRANCH              Branche à déployer (défaut: main)

Exemples:
    $0                    # Déployer la branche main
    $0 develop           # Déployer la branche develop
    $0 -f main          # Forcer le déploiement de main
    $0 -s develop       # Déployer develop sans sauvegarde
    $0 -r               # Effectuer un rollback

EOF
}

# Fonction principale
main() {
    # Variables par défaut
    local branch="main"
    local force="false"
    local skip_backup="false"
    local rollback="false"
    local show_status="false"
    local show_logs="false"
    
    # Parser les arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -f|--force)
                force="true"
                shift
                ;;
            -s|--skip-backup)
                skip_backup="true"
                shift
                ;;
            -r|--rollback)
                rollback="true"
                shift
                ;;
            --status)
                show_status="true"
                shift
                ;;
            --logs)
                show_logs="true"
                shift
                ;;
            -*)
                log "ERROR" "Option inconnue: $1"
                show_help
                exit 1
                ;;
            *)
                branch="$1"
                shift
                ;;
        esac
    done
    
    # Créer les répertoires nécessaires
    mkdir -p "$LOG_DIR" "$BACKUP_DIR"
    
    # Traitement des options spéciales
    if [[ "$show_status" == "true" ]]; then
        if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
            docker-compose ps
        else
            log "INFO" "Services de développement"
            ps aux | grep -E "(python|node)" | grep -v grep || true
        fi
        exit 0
    fi
    
    if [[ "$show_logs" == "true" ]]; then
        if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
            docker-compose logs --tail=100 -f
        else
            log "INFO" "Logs des services de développement"
            tail -f "$LOG_DIR"/*.log 2>/dev/null || true
        fi
        exit 0
    fi
    
    if [[ "$rollback" == "true" ]]; then
        rollback_deployment
        exit $?
    fi
    
    # Déploiement normal
    log "INFO" "Démarrage du déploiement automatique..."
    log "INFO" "Branche: $branch"
    log "INFO" "Force: $force"
    log "INFO" "Skip backup: $skip_backup"
    
    # Vérifier les prérequis
    check_prerequisites
    
    # Créer une sauvegarde
    create_backup "$skip_backup"
    
    # Mettre à jour le dépôt
    update_repository "$branch" "$force"
    
    # Construire l'application
    build_application
    
    # Déployer
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        deploy_docker
    else
        deploy_local
    fi
    
    # Vérifier la santé
    if check_health; then
        log "SUCCESS" "Déploiement terminé avec succès!"
    else
        log "ERROR" "Déploiement terminé avec des erreurs"
        log "WARNING" "Considérez un rollback avec: $0 -r"
        exit 1
    fi
}

# Gestion des signaux
trap 'log "WARNING" "Interruption reçue, nettoyage..."; cleanup; exit 1' INT TERM
trap 'cleanup' EXIT

# Exécution du script principal
main "$@"
