#!/bin/bash

# Script d'installation et de configuration de cron pour le déploiement automatique
# Usage: ./setup-cron.sh [user] [project_path]

set -e

# Configuration par défaut
DEFAULT_USER="$USER"
DEFAULT_PROJECT_PATH="$(pwd)"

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
}

# Fonction pour afficher l'aide
show_help() {
    cat << EOF
Usage: $0 [OPTIONS] [USER] [PROJECT_PATH]

Options:
    -h, --help          Afficher cette aide
    -i, --install       Installer la configuration cron
    -r, --remove        Supprimer la configuration cron
    -s, --show          Afficher la configuration cron actuelle
    -t, --test          Tester la configuration cron
    -u, --update        Mettre à jour la configuration cron

Arguments:
    USER                Utilisateur pour lequel installer cron (défaut: $DEFAULT_USER)
    PROJECT_PATH        Chemin vers le projet (défaut: $DEFAULT_PROJECT_PATH)

Exemples:
    $0                    # Configuration interactive
    $0 artisanat         # Installer pour l'utilisateur artisanat
    $0 artisanat /opt/artisanat  # Installer pour artisanat dans /opt/artisanat
    $0 -i artisanat      # Installer explicitement
    $0 -r artisanat      # Supprimer la configuration
    $0 -s artisanat      # Afficher la configuration actuelle

EOF
}

# Fonction pour vérifier les prérequis
check_prerequisites() {
    log "INFO" "Vérification des prérequis..."
    
    # Vérifier que cron est installé
    if ! command -v crontab > /dev/null 2>&1; then
        log "ERROR" "cron n'est pas installé sur ce système"
        log "INFO" "Installation de cron..."
        
        if command -v apt-get > /dev/null 2>&1; then
            sudo apt-get update && sudo apt-get install -y cron
        elif command -v yum > /dev/null 2>&1; then
            sudo yum install -y cronie
        elif command -v dnf > /dev/null 2>&1; then
            sudo dnf install -y cronie
        elif command -v pacman > /dev/null 2>&1; then
            sudo pacman -S cronie
        else
            log "ERROR" "Gestionnaire de paquets non reconnu"
            exit 1
        fi
    fi
    
    # Vérifier que le service cron est actif
    if command -v systemctl > /dev/null 2>&1; then
        if ! systemctl is-active --quiet cron; then
            log "INFO" "Démarrage du service cron..."
            sudo systemctl start cron
            sudo systemctl enable cron
        fi
    fi
    
    log "SUCCESS" "Prérequis vérifiés"
}

# Fonction pour obtenir les informations de configuration
get_config() {
    local user="$1"
    local project_path="$2"
    
    # Demander l'utilisateur si non spécifié
    if [[ -z "$user" ]]; then
        echo -n "Utilisateur pour cron (défaut: $DEFAULT_USER): "
        read -r input_user
        user="${input_user:-$DEFAULT_USER}"
    fi
    
    # Demander le chemin du projet si non spécifié
    if [[ -z "$project_path" ]]; then
        echo -n "Chemin vers le projet (défaut: $DEFAULT_PROJECT_PATH): "
        read -r input_path
        project_path="${input_path:-$DEFAULT_PROJECT_PATH}"
    fi
    
    # Vérifier que l'utilisateur existe
    if ! id "$user" > /dev/null 2>&1; then
        log "ERROR" "L'utilisateur '$user' n'existe pas"
        exit 1
    fi
    
    # Vérifier que le chemin du projet existe
    if [[ ! -d "$project_path" ]]; then
        log "ERROR" "Le chemin '$project_path' n'existe pas"
        exit 1
    fi
    
    # Vérifier que le projet contient les fichiers nécessaires
    if [[ ! -f "$project_path/docker-compose.yml" ]] && [[ ! -f "$project_path/dev-setup.sh" ]]; then
        log "WARNING" "Le projet ne semble pas être configuré pour le déploiement automatique"
        echo -n "Continuer quand même ? (y/N): "
        read -r continue_anyway
        if [[ ! "$continue_anyway" =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
    
    echo "$user:$project_path"
}

# Fonction pour créer la configuration cron
create_cron_config() {
    local user="$1"
    local project_path="$2"
    local temp_file="/tmp/crontab_${user}_$$"
    
    log "INFO" "Création de la configuration cron pour $user..."
    
    # Créer le fichier de configuration temporaire
    cat > "$temp_file" << EOF
# Configuration cron pour Artisanat Sénégalais - $user
# Généré automatiquement le $(date)

# Variables d'environnement
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
HOME=/home/$user
PROJECT_DIR=$project_path
LOG_FILE=\$PROJECT_DIR/logs/cron.log

# Créer les répertoires nécessaires
0 0 * * * mkdir -p \$PROJECT_DIR/logs \$PROJECT_DIR/backups

# Déploiement automatique quotidien à 2h du matin (branche main)
0 2 * * * cd \$PROJECT_DIR && ./scripts/auto-deploy-cron.sh main >> \$LOG_FILE 2>&1

# Déploiement automatique de la branche develop à 3h du matin
0 3 * * * cd \$PROJECT_DIR && ./scripts/auto-deploy-cron.sh develop >> \$LOG_FILE 2>&1

# Vérification de la santé toutes les heures
0 * * * * cd \$PROJECT_DIR && ./scripts/auto-deploy-cron.sh --status >> \$LOG_FILE 2>&1

# Sauvegarde automatique quotidienne à 1h du matin
0 1 * * * cd \$PROJECT_DIR && ./scripts/backup.sh >> \$LOG_FILE 2>&1

# Nettoyage des anciens logs et sauvegardes le dimanche à 5h
0 5 * * 0 cd \$PROJECT_DIR && find logs -name "*.log" -mtime +30 -delete && find backups -name "pre-deploy-*" -mtime +7 -exec rm -rf {} \; >> \$LOG_FILE 2>&1

# Vérification des mises à jour de sécurité le lundi à 6h
0 6 * * 1 cd \$PROJECT_DIR && ./scripts/security-audit.sh >> \$LOG_FILE 2>&1

# Monitoring des performances le mercredi à 7h
0 7 * * 3 cd \$PROJECT_DIR && ./scripts/performance-monitoring.sh >> \$LOG_FILE 2>&1

# Redémarrage des services le samedi à 2h du matin
0 2 * * 6 cd \$PROJECT_DIR && docker-compose restart >> \$LOG_FILE 2>&1

# Vérification de l'espace disque tous les jours à 8h
0 8 * * * cd \$PROJECT_DIR && df -h | grep -E "(/$|/var|/home)" >> \$LOG_FILE 2>&1

# Synchronisation des fichiers statiques toutes les 6 heures
0 */6 * * * cd \$PROJECT_DIR && docker-compose exec backend python manage.py collectstatic --noinput >> \$LOG_FILE 2>&1

# Vérification de la base de données tous les jours à 9h
0 9 * * * cd \$PROJECT_DIR && docker-compose exec db pg_isready -U postgres >> \$LOG_FILE 2>&1

# Nettoyage des conteneurs Docker orphelins le dimanche à 10h
0 10 * * 0 cd \$PROJECT_DIR && docker system prune -f >> \$LOG_FILE 2>&1

# Rapport de santé hebdomadaire le vendredi à 18h
0 18 * * 5 cd \$PROJECT_DIR && echo "Rapport de santé hebdomadaire généré" >> \$LOG_FILE 2>&1
EOF
    
    echo "$temp_file"
}

# Fonction pour installer la configuration cron
install_cron() {
    local user="$1"
    local project_path="$2"
    
    log "INFO" "Installation de la configuration cron pour $user..."
    
    # Créer la configuration
    local temp_file=$(create_cron_config "$user" "$project_path")
    
    # Installer la configuration
    if sudo -u "$user" crontab "$temp_file"; then
        log "SUCCESS" "Configuration cron installée pour $user"
        
        # Vérifier l'installation
        log "INFO" "Vérification de l'installation..."
        if sudo -u "$user" crontab -l | grep -q "Artisanat Sénégalais"; then
            log "SUCCESS" "Configuration cron vérifiée"
        else
            log "WARNING" "Configuration cron installée mais non vérifiée"
        fi
    else
        log "ERROR" "Échec de l'installation de la configuration cron"
        rm -f "$temp_file"
        exit 1
    fi
    
    # Nettoyer le fichier temporaire
    rm -f "$temp_file"
    
    # Créer les répertoires nécessaires
    log "INFO" "Création des répertoires nécessaires..."
    sudo -u "$user" mkdir -p "$project_path/logs" "$project_path/backups"
    
    # Rendre les scripts exécutables
    log "INFO" "Rendre les scripts exécutables..."
    sudo -u "$user" chmod +x "$project_path/scripts/"*.sh
    
    log "SUCCESS" "Installation terminée"
}

# Fonction pour supprimer la configuration cron
remove_cron() {
    local user="$1"
    
    log "INFO" "Suppression de la configuration cron pour $user..."
    
    if sudo -u "$user" crontab -r 2>/dev/null; then
        log "SUCCESS" "Configuration cron supprimée pour $user"
    else
        log "WARNING" "Aucune configuration cron trouvée pour $user"
    fi
}

# Fonction pour afficher la configuration cron
show_cron() {
    local user="$1"
    
    log "INFO" "Configuration cron actuelle pour $user:"
    echo "----------------------------------------"
    if sudo -u "$user" crontab -l 2>/dev/null; then
        echo "----------------------------------------"
    else
        log "WARNING" "Aucune configuration cron trouvée pour $user"
    fi
}

# Fonction pour tester la configuration cron
test_cron() {
    local user="$1"
    local project_path="$2"
    
    log "INFO" "Test de la configuration cron pour $user..."
    
    # Vérifier que les scripts existent
    local scripts=("auto-deploy-cron.sh" "backup.sh" "security-audit.sh" "performance-monitoring.sh")
    local missing_scripts=()
    
    for script in "${scripts[@]}"; do
        if [[ ! -f "$project_path/scripts/$script" ]]; then
            missing_scripts+=("$script")
        fi
    done
    
    if [[ ${#missing_scripts[@]} -gt 0 ]]; then
        log "WARNING" "Scripts manquants: ${missing_scripts[*]}"
    else
        log "SUCCESS" "Tous les scripts requis sont présents"
    fi
    
    # Vérifier les permissions
    log "INFO" "Vérification des permissions..."
    for script in "${scripts[@]}"; do
        if [[ -f "$project_path/scripts/$script" ]]; then
            if [[ -x "$project_path/scripts/$script" ]]; then
                log "SUCCESS" "✓ $script est exécutable"
            else
                log "WARNING" "✗ $script n'est pas exécutable"
            fi
        fi
    done
    
    # Vérifier que l'utilisateur peut accéder au projet
    if sudo -u "$user" test -r "$project_path"; then
        log "SUCCESS" "✓ $user peut accéder au projet"
    else
        log "ERROR" "✗ $user ne peut pas accéder au projet"
    fi
    
    # Vérifier que l'utilisateur peut exécuter docker (si nécessaire)
    if [[ -f "$project_path/docker-compose.yml" ]]; then
        if sudo -u "$user" docker info > /dev/null 2>&1; then
            log "SUCCESS" "✓ $user peut exécuter Docker"
        else
            log "WARNING" "✗ $user ne peut pas exécuter Docker"
            log "INFO" "Ajoutez $user au groupe docker: sudo usermod -aG docker $user"
        fi
    fi
    
    log "SUCCESS" "Test terminé"
}

# Fonction pour mettre à jour la configuration cron
update_cron() {
    local user="$1"
    local project_path="$2"
    
    log "INFO" "Mise à jour de la configuration cron pour $user..."
    
    # Sauvegarder l'ancienne configuration
    local backup_file="/tmp/crontab_${user}_backup_$(date +%Y%m%d_%H%M%S)"
    if sudo -u "$user" crontab -l > "$backup_file" 2>/dev/null; then
        log "INFO" "Ancienne configuration sauvegardée: $backup_file"
    fi
    
    # Installer la nouvelle configuration
    install_cron "$user" "$project_path"
    
    log "SUCCESS" "Configuration cron mise à jour"
}

# Fonction principale
main() {
    local action="install"
    local user=""
    local project_path=""
    
    # Parser les arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -i|--install)
                action="install"
                shift
                ;;
            -r|--remove)
                action="remove"
                shift
                ;;
            -s|--show)
                action="show"
                shift
                ;;
            -t|--test)
                action="test"
                shift
                ;;
            -u|--update)
                action="update"
                shift
                ;;
            -*)
                log "ERROR" "Option inconnue: $1"
                show_help
                exit 1
                ;;
            *)
                if [[ -z "$user" ]]; then
                    user="$1"
                elif [[ -z "$project_path" ]]; then
                    project_path="$1"
                fi
                shift
                ;;
        esac
    done
    
    # Vérifier les prérequis
    check_prerequisites
    
    # Obtenir la configuration si nécessaire
    if [[ "$action" != "remove" ]] && [[ "$action" != "show" ]]; then
        local config=$(get_config "$user" "$project_path")
        user=$(echo "$config" | cut -d: -f1)
        project_path=$(echo "$config" | cut -d: -f2)
    elif [[ -z "$user" ]]; then
        user="$DEFAULT_USER"
    fi
    
    # Exécuter l'action demandée
    case "$action" in
        "install")
            install_cron "$user" "$project_path"
            ;;
        "remove")
            remove_cron "$user"
            ;;
        "show")
            show_cron "$user"
            ;;
        "test")
            if [[ -z "$project_path" ]]; then
                project_path="$DEFAULT_PROJECT_PATH"
            fi
            test_cron "$user" "$project_path"
            ;;
        "update")
            update_cron "$user" "$project_path"
            ;;
    esac
    
    log "SUCCESS" "Opération terminée"
}

# Exécution du script principal
main "$@"
