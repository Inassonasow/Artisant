#!/bin/bash

# Script de déploiement en production pour Artisanat Sénégalais
# Usage: ./production-deploy.sh [OPTIONS]

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$PROJECT_DIR/.env.production"
BACKUP_DIR="$PROJECT_DIR/backups/production"
LOG_DIR="$PROJECT_DIR/logs"
LOCK_FILE="$PROJECT_DIR/.production-deploy.lock"

# Couleurs pour les logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Variables globales
DEPLOYMENT_START_TIME=$(date +%s)
DEPLOYMENT_ID="prod-$(date +%Y%m%d-%H%M%S)"
VERBOSE_MODE=false
DRY_RUN=false
SKIP_BACKUP=false
SKIP_TESTS=false
SKIP_MIGRATIONS=false
FORCE_DEPLOY=false
ROLLBACK_ON_FAILURE=true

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
        "DEPLOY")
            echo -e "${PURPLE}[$timestamp] DEPLOY:${NC} $message"
            ;;
        "VERBOSE")
            if [[ "$VERBOSE_MODE" == "true" ]]; then
                echo -e "${CYAN}[$timestamp] VERBOSE:${NC} $message"
            fi
            ;;
    esac
    
    # Écrire dans le fichier de log
    echo "[$timestamp] $level: $message" >> "$LOG_DIR/production-deploy.log"
}

# Fonction pour afficher l'aide
show_help() {
    cat << EOF
Usage: $0 [OPTIONS]

Options:
    -h, --help              Afficher cette aide
    -v, --verbose           Mode verbeux
    -d, --dry-run           Simulation du déploiement (pas de modifications)
    --skip-backup           Ignorer la sauvegarde pré-déploiement
    --skip-tests            Ignorer les tests de validation
    --skip-migrations       Ignorer les migrations de base de données
    --force                 Forcer le déploiement même en cas d'erreurs
    --no-rollback           Ne pas effectuer de rollback automatique en cas d'échec
    --rollback              Effectuer un rollback vers la version précédente
    --status                Afficher le statut du déploiement
    --logs                  Afficher les logs du déploiement

Exemples:
    $0                      # Déploiement normal
    $0 -v                  # Mode verbeux
    $0 -d                  # Simulation
    $0 --skip-tests        # Ignorer les tests
    $0 --rollback          # Rollback
    $0 --status            # Statut

EOF
}

# Fonction pour vérifier les prérequis
check_prerequisites() {
    log "INFO" "Vérification des prérequis pour le déploiement en production..."
    
    # Vérifier que nous sommes sur un environnement de production
    if [[ "$NODE_ENV" != "production" ]] && [[ "$DJANGO_SETTINGS_MODULE" != "artisanat_api.production_settings" ]]; then
        log "WARNING" "Variables d'environnement de production non détectées"
        echo -n "Continuer quand même ? (y/N): "
        read -r continue_anyway
        if [[ ! "$continue_anyway" =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
    
    # Vérifier les commandes nécessaires
    local commands=("git" "docker" "docker-compose" "curl" "jq")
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
    
    # Vérifier que l'utilisateur a les permissions nécessaires
    if [[ ! -w "$PROJECT_DIR" ]]; then
        log "ERROR" "Permissions insuffisantes sur le répertoire du projet"
        exit 1
    fi
    
    # Créer les répertoires nécessaires
    mkdir -p "$BACKUP_DIR" "$LOG_DIR"
    
    log "SUCCESS" "Prérequis vérifiés"
}

# Fonction pour vérifier l'état actuel
check_current_state() {
    log "INFO" "Vérification de l'état actuel de l'application..."
    
    # Vérifier le statut des services
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        cd "$PROJECT_DIR"
        local services_status=$(docker-compose ps --format json | jq -r '.[] | "\(.Name): \(.State)"')
        log "VERBOSE" "Statut des services:"
        echo "$services_status" | while read line; do
            log "VERBOSE" "  $line"
        done
    fi
    
    # Vérifier la version actuelle
    local current_version=$(git rev-parse HEAD 2>/dev/null || echo "unknown")
    local current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")
    
    log "INFO" "Version actuelle: $current_version ($current_branch)"
    
    # Vérifier l'espace disque
    local disk_usage=$(df / | tail -1 | awk '{print $5}' | cut -d'%' -f1)
    if [[ $disk_usage -gt 90 ]]; then
        log "WARNING" "Espace disque faible: ${disk_usage}%"
        if [[ "$FORCE_DEPLOY" != "true" ]]; then
            echo -n "Continuer quand même ? (y/N): "
            read -r continue_anyway
            if [[ ! "$continue_anyway" =~ ^[Yy]$ ]]; then
                exit 1
            fi
        fi
    fi
    
    log "SUCCESS" "État actuel vérifié"
}

# Fonction pour créer une sauvegarde
create_backup() {
    if [[ "$SKIP_BACKUP" == "true" ]]; then
        log "INFO" "Sauvegarde ignorée (--skip-backup)"
        return 0
    fi
    
    log "INFO" "Création d'une sauvegarde pré-déploiement..."
    
    local backup_path="$BACKUP_DIR/$DEPLOYMENT_ID"
    mkdir -p "$backup_path"
    
    # Sauvegarder la base de données
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        cd "$PROJECT_DIR"
        log "VERBOSE" "Sauvegarde de la base de données..."
        if docker-compose exec -T db pg_dump -U postgres artisanat > "$backup_path/database.sql" 2>/dev/null; then
            log "SUCCESS" "Base de données sauvegardée"
        else
            log "WARNING" "Impossible de sauvegarder la base de données"
        fi
    fi
    
    # Sauvegarder les fichiers média
    if [[ -d "$PROJECT_DIR/backend/media" ]]; then
        log "VERBOSE" "Sauvegarde des fichiers média..."
        cp -r "$PROJECT_DIR/backend/media" "$backup_path/"
    fi
    
    # Sauvegarder les fichiers statiques
    if [[ -d "$PROJECT_DIR/backend/static" ]]; then
        log "VERBOSE" "Sauvegarde des fichiers statiques..."
        cp -r "$PROJECT_DIR/backend/static" "$backup_path/"
    fi
    
    # Sauvegarder la configuration
    if [[ -f "$PROJECT_DIR/.env" ]]; then
        cp "$PROJECT_DIR/.env" "$backup_path/"
    fi
    
    # Créer un fichier de métadonnées
    cat > "$backup_path/metadata.json" << EOF
{
    "backup_date": "$(date -Iseconds)",
    "backup_type": "pre-production-deploy",
    "deployment_id": "$DEPLOYMENT_ID",
    "git_commit": "$(git rev-parse HEAD 2>/dev/null || echo 'unknown')",
    "git_branch": "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'unknown')",
    "deployment_script": "$(basename "$0")"
}
EOF
    
    log "SUCCESS" "Sauvegarde créée: $backup_path"
}

# Fonction pour mettre à jour le code
update_code() {
    log "INFO" "Mise à jour du code source..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "VERBOSE" "DRY RUN: Simulation de la mise à jour du code"
        return 0
    fi
    
    # Récupérer les dernières modifications
    git fetch origin
    
    # Vérifier s'il y a des modifications locales
    if ! git diff-index --quiet HEAD --; then
        log "WARNING" "Modifications locales détectées"
        git stash push -m "Auto-stash before production deployment $DEPLOYMENT_ID"
    fi
    
    # Basculer sur la branche de production
    local production_branch="main"
    if git show-ref --verify --quiet "refs/remotes/origin/production"; then
        production_branch="production"
    fi
    
    git checkout "$production_branch"
    git pull origin "$production_branch"
    
    log "SUCCESS" "Code mis à jour vers $production_branch"
}

# Fonction pour construire l'application
build_application() {
    log "INFO" "Construction de l'application..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "VERBOSE" "DRY RUN: Simulation de la construction"
        return 0
    fi
    
    # Construire le backend
    if [[ -f "$PROJECT_DIR/backend/requirements.txt" ]]; then
        log "VERBOSE" "Installation des dépendances Python..."
        cd "$PROJECT_DIR/backend"
        pip install -r requirements.txt --no-cache-dir
        
        # Vérifier la configuration
        python manage.py check --deploy
    fi
    
    # Construire le frontend
    if [[ -f "$PROJECT_DIR/frontend/package.json" ]]; then
        log "VERBOSE" "Installation des dépendances Node.js..."
        cd "$PROJECT_DIR/frontend"
        npm ci --only=production
        
        log "VERBOSE" "Construction du frontend..."
        npm run build
    fi
    
    log "SUCCESS" "Application construite"
}

# Fonction pour exécuter les migrations
run_migrations() {
    if [[ "$SKIP_MIGRATIONS" == "true" ]]; then
        log "INFO" "Migrations ignorées (--skip-migrations)"
        return 0
    fi
    
    log "INFO" "Exécution des migrations de base de données..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "VERBOSE" "DRY RUN: Simulation des migrations"
        return 0
    fi
    
    cd "$PROJECT_DIR/backend"
    
    # Vérifier les migrations en attente
    local pending_migrations=$(python manage.py showmigrations --list | grep -c "\[ \]" || echo "0")
    if [[ $pending_migrations -gt 0 ]]; then
        log "INFO" "Migrations en attente: $pending_migrations"
        
        # Créer une sauvegarde de la base avant les migrations
        if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
            cd "$PROJECT_DIR"
            local migration_backup="$BACKUP_DIR/${DEPLOYMENT_ID}_pre_migration.sql"
            if docker-compose exec -T db pg_dump -U postgres artisanat > "$migration_backup" 2>/dev/null; then
                log "VERBOSE" "Sauvegarde pré-migration créée: $migration_backup"
            fi
        fi
        
        # Exécuter les migrations
        cd "$PROJECT_DIR/backend"
        python manage.py migrate
        
        log "SUCCESS" "Migrations exécutées"
    else
        log "INFO" "Aucune migration en attente"
    fi
}

# Fonction pour exécuter les tests
run_tests() {
    if [[ "$SKIP_TESTS" == "true" ]]; then
        log "INFO" "Tests ignorés (--skip-tests)"
        return 0
    fi
    
    log "INFO" "Exécution des tests de validation..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "VERBOSE" "DRY RUN: Simulation des tests"
        return 0
    fi
    
    # Tests backend
    if [[ -f "$PROJECT_DIR/backend/manage.py" ]]; then
        cd "$PROJECT_DIR/backend"
        log "VERBOSE" "Tests Django..."
        python manage.py test --verbosity=2
        
        log "VERBOSE" "Vérification de la configuration..."
        python manage.py check --deploy
    fi
    
    # Tests frontend
    if [[ -f "$PROJECT_DIR/frontend/package.json" ]]; then
        cd "$PROJECT_DIR/frontend"
        log "VERBOSE" "Tests frontend..."
        npm test -- --passWithNoTests
    fi
    
    # Tests d'intégration
    if [[ -f "$PROJECT_DIR/scripts/test-app.sh" ]]; then
        log "VERBOSE" "Tests d'intégration..."
        bash "$PROJECT_DIR/scripts/test-app.sh" --skip-backend --skip-frontend
    fi
    
    log "SUCCESS" "Tests terminés"
}

# Fonction pour déployer l'application
deploy_application() {
    log "INFO" "Déploiement de l'application..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "VERBOSE" "DRY RUN: Simulation du déploiement"
        return 0
    fi
    
    cd "$PROJECT_DIR"
    
    # Arrêter les services existants
    log "VERBOSE" "Arrêt des services existants..."
    docker-compose down --remove-orphans
    
    # Reconstruire les images
    log "VERBOSE" "Reconstruction des images Docker..."
    docker-compose build --no-cache
    
    # Démarrer les services
    log "VERBOSE" "Démarrage des services..."
    docker-compose up -d
    
    # Attendre que les services soient prêts
    log "VERBOSE" "Attente du démarrage des services..."
    sleep 60
    
    # Vérifier la santé des services
    log "VERBOSE" "Vérification de la santé des services..."
    local max_attempts=10
    local attempt=1
    
    while [[ $attempt -le $max_attempts ]]; do
        if docker-compose ps | grep -q "Up"; then
            log "SUCCESS" "Services démarrés avec succès"
            break
        fi
        
        if [[ $attempt -eq $max_attempts ]]; then
            log "ERROR" "Échec du démarrage des services après $max_attempts tentatives"
            return 1
        fi
        
        log "VERBOSE" "Tentative $attempt/$max_attempts, attente..."
        sleep 30
        ((attempt++))
    done
    
    log "SUCCESS" "Application déployée"
}

# Fonction pour vérifier la santé post-déploiement
check_post_deployment_health() {
    log "INFO" "Vérification de la santé post-déploiement..."
    
    local health_checks=(
        "http://localhost:8000/api/categories/"
        "http://localhost:3000/"
    )
    
    local failed_checks=0
    local max_attempts=5
    local attempt=1
    
    while [[ $attempt -le $max_attempts ]]; do
        failed_checks=0
        
        for url in "${health_checks[@]}"; do
            if curl -f -s "$url" > /dev/null 2>&1; then
                log "VERBOSE" "✓ $url"
            else
                log "VERBOSE" "✗ $url"
                ((failed_checks++))
            fi
        done
        
        if [[ $failed_checks -eq 0 ]]; then
            log "SUCCESS" "Tous les contrôles de santé ont réussi"
            return 0
        fi
        
        if [[ $attempt -lt $max_attempts ]]; then
            log "VERBOSE" "Tentative $attempt/$max_attempts, attente..."
            sleep 30
        fi
        
        ((attempt++))
    done
    
    log "ERROR" "$failed_checks contrôle(s) de santé ont échoué après $max_attempts tentatives"
    return 1
}

# Fonction pour effectuer un rollback
rollback_deployment() {
    log "WARNING" "Rollback du déploiement..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "VERBOSE" "DRY RUN: Simulation du rollback"
        return 0
    fi
    
    # Trouver la dernière sauvegarde
    local latest_backup=$(find "$BACKUP_DIR" -name "prod-*" -type d | sort | tail -1)
    
    if [[ -z "$latest_backup" ]]; then
        log "ERROR" "Aucune sauvegarde trouvée pour le rollback"
        return 1
    fi
    
    log "INFO" "Restauration depuis: $latest_backup"
    
    # Restaurer la base de données
    if [[ -f "$latest_backup/database.sql" ]]; then
        cd "$PROJECT_DIR"
        if docker-compose exec -T db psql -U postgres artisanat < "$latest_backup/database.sql" 2>/dev/null; then
            log "SUCCESS" "Base de données restaurée"
        else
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
    cd "$PROJECT_DIR"
    docker-compose restart
    
    log "SUCCESS" "Rollback terminé"
}

# Fonction pour nettoyer
cleanup() {
    log "INFO" "Nettoyage..."
    
    # Supprimer le fichier de verrouillage
    rm -f "$LOCK_FILE"
    
    # Nettoyer les anciennes sauvegardes (garder les 5 plus récentes)
    if [[ -d "$BACKUP_DIR" ]]; then
        cd "$BACKUP_DIR"
        ls -t | grep "prod-" | tail -n +6 | xargs -r rm -rf
    fi
    
    log "SUCCESS" "Nettoyage terminé"
}

# Fonction pour afficher le statut
show_status() {
    log "INFO" "Statut du déploiement en production:"
    echo "----------------------------------------"
    
    # Statut des services
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        cd "$PROJECT_DIR"
        echo "SERVICES:"
        docker-compose ps
        echo ""
    fi
    
    # Dernières sauvegardes
    echo "SAUVEGARDES:"
    if [[ -d "$BACKUP_DIR" ]]; then
        ls -la "$BACKUP_DIR" | head -10
    else
        echo "  Aucune sauvegarde trouvée"
    fi
    echo ""
    
    # Logs récents
    echo "LOGS RÉCENTS:"
    if [[ -f "$LOG_DIR/production-deploy.log" ]]; then
        tail -10 "$LOG_DIR/production-deploy.log"
    else
        echo "  Aucun log trouvé"
    fi
}

# Fonction pour afficher les logs
show_logs() {
    if [[ -f "$LOG_DIR/production-deploy.log" ]]; then
        if [[ "$1" == "all" ]]; then
            cat "$LOG_DIR/production-deploy.log"
        else
            tail -50 "$LOG_DIR/production-deploy.log"
        fi
    else
        log "ERROR" "Aucun fichier de log trouvé"
    fi
}

# Fonction principale
main() {
    local action="deploy"
    
    # Parser les arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -v|--verbose)
                VERBOSE_MODE=true
                shift
                ;;
            -d|--dry-run)
                DRY_RUN=true
                shift
                ;;
            --skip-backup)
                SKIP_BACKUP=true
                shift
                ;;
            --skip-tests)
                SKIP_TESTS=true
                shift
                ;;
            --skip-migrations)
                SKIP_MIGRATIONS=true
                shift
                ;;
            --force)
                FORCE_DEPLOY=true
                shift
                ;;
            --no-rollback)
                ROLLBACK_ON_FAILURE=false
                shift
                ;;
            --rollback)
                action="rollback"
                shift
                ;;
            --status)
                action="status"
                shift
                ;;
            --logs)
                action="logs"
                shift
                ;;
            -*)
                log "ERROR" "Option inconnue: $1"
                show_help
                exit 1
                ;;
            *)
                shift
                ;;
        esac
    done
    
    # Traitement des actions spéciales
    case "$action" in
        "rollback")
            rollback_deployment
            exit $?
            ;;
        "status")
            show_status
            exit 0
            ;;
        "logs")
            show_logs
            exit 0
            ;;
    esac
    
    # Déploiement normal
    log "DEPLOY" "Démarrage du déploiement en production: $DEPLOYMENT_ID"
    log "INFO" "Mode dry-run: $DRY_RUN"
    log "INFO" "Options: Backup=$([[ "$SKIP_BACKUP" != "true" ]] && echo "Oui" || echo "Non") Tests=$([[ "$SKIP_TESTS" != "true" ]] && echo "Oui" || echo "Non") Migrations=$([[ "$SKIP_MIGRATIONS" != "true" ]] && echo "Oui" || echo "Non")"
    
    # Vérifier les prérequis
    check_prerequisites
    
    # Vérifier l'état actuel
    check_current_state
    
    # Créer une sauvegarde
    create_backup
    
    # Mettre à jour le code
    update_code
    
    # Construire l'application
    build_application
    
    # Exécuter les migrations
    run_migrations
    
    # Exécuter les tests
    run_tests
    
    # Déployer l'application
    if deploy_application; then
        # Vérifier la santé post-déploiement
        if check_post_deployment_health; then
            log "SUCCESS" "Déploiement en production terminé avec succès!"
            
            # Calculer la durée
            local deployment_end_time=$(date +%s)
            local deployment_duration=$((deployment_end_time - DEPLOYMENT_START_TIME))
            log "INFO" "Durée totale du déploiement: ${deployment_duration} secondes"
            
            # Nettoyer
            cleanup
            
            exit 0
        else
            log "ERROR" "Échec des contrôles de santé post-déploiement"
        fi
    else
        log "ERROR" "Échec du déploiement de l'application"
    fi
    
    # En cas d'échec, effectuer un rollback si activé
    if [[ "$ROLLBACK_ON_FAILURE" == "true" ]]; then
        log "WARNING" "Tentative de rollback automatique..."
        if rollback_deployment; then
            log "SUCCESS" "Rollback automatique réussi"
        else
            log "ERROR" "Échec du rollback automatique"
        fi
    fi
    
    # Nettoyer
    cleanup
    
    log "ERROR" "Déploiement en production échoué"
    exit 1
}

# Gestion des signaux
trap 'log "WARNING" "Interruption reçue, nettoyage..."; cleanup; exit 1' INT TERM
trap 'cleanup' EXIT

# Exécution du script principal
main "$@"
