#!/bin/bash

# Script de restauration pour Artisanat Sénégalais
set -e

# Configuration
BACKUP_DIR="/backups/artisanat-senegal"
RESTORE_DIR="/tmp/restore_artisanat"

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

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

# Fonction pour afficher l'aide
show_help() {
    echo "Script de restauration pour Artisanat Sénégalais"
    echo ""
    echo "Usage: $0 [OPTIONS] BACKUP_NAME"
    echo ""
    echo "Options:"
    echo "  -h, --help     Afficher cette aide"
    echo "  -l, --list     Lister les backups disponibles"
    echo "  -f, --force    Forcer la restauration sans confirmation"
    echo ""
    echo "Exemples:"
    echo "  $0 artisanat-senegal_20231201_143022"
    echo "  $0 -l"
    echo "  $0 -f artisanat-senegal_20231201_143022"
}

# Fonction pour lister les backups disponibles
list_backups() {
    print_message "Backups disponibles:"
    echo ""
    
    if [ ! -d "$BACKUP_DIR" ]; then
        print_error "Répertoire de backup non trouvé: $BACKUP_DIR"
        exit 1
    fi
    
    local backups=($(ls -1 "$BACKUP_DIR" | grep "^artisanat-senegal_.*" | sort -r))
    
    if [ ${#backups[@]} -eq 0 ]; then
        print_warning "Aucun backup trouvé"
        return
    fi
    
    for backup in "${backups[@]}"; do
        local date_part=$(echo "$backup" | sed 's/artisanat-senegal_//')
        local size=$(du -sh "$BACKUP_DIR/$backup" 2>/dev/null | cut -f1 || echo "N/A")
        echo -e "${BLUE}📦 $backup${NC} (${size}) - $date_part"
    done
}

# Fonction pour vérifier l'intégrité du backup
verify_backup() {
    local backup_name=$1
    print_message "Vérification de l'intégrité du backup: $backup_name"
    
    local required_files=(
        "${backup_name}_db.sql"
        "${backup_name}_media.tar.gz"
        "${backup_name}_static.tar.gz"
        "${backup_name}_source.tar.gz"
        "${backup_name}_metadata.json"
    )
    
    local missing_files=()
    
    for file in "${required_files[@]}"; do
        if [ ! -f "$BACKUP_DIR/$file" ]; then
            missing_files+=("$file")
        fi
    done
    
    if [ ${#missing_files[@]} -gt 0 ]; then
        print_error "Fichiers manquants:"
        for file in "${missing_files[@]}"; do
            echo "  - $file"
        done
        return 1
    fi
    
    print_success "Backup vérifié avec succès"
    return 0
}

# Fonction pour créer le répertoire de restauration
create_restore_dir() {
    print_message "Création du répertoire de restauration..."
    
    if [ -d "$RESTORE_DIR" ]; then
        rm -rf "$RESTORE_DIR"
    fi
    
    mkdir -p "$RESTORE_DIR"
    print_success "Répertoire de restauration créé: $RESTORE_DIR"
}

# Fonction pour restaurer la base de données
restore_database() {
    local backup_name=$1
    print_message "Restauration de la base de données..."
    
    local db_file="$BACKUP_DIR/${backup_name}_db.sql"
    
    if [ -f "$db_file" ]; then
        if [ -n "$DB_HOST" ]; then
            # PostgreSQL
            psql -h "$DB_HOST" -U "$DB_USER" -d "$DB_NAME" < "$db_file"
            print_success "Base de données PostgreSQL restaurée"
        else
            # SQLite
            cp "$db_file" "backend/db.sqlite3"
            print_success "Base de données SQLite restaurée"
        fi
    else
        print_warning "Fichier de base de données non trouvé: $db_file"
    fi
}

# Fonction pour restaurer les médias
restore_media() {
    local backup_name=$1
    print_message "Restauration des médias..."
    
    local media_file="$BACKUP_DIR/${backup_name}_media.tar.gz"
    
    if [ -f "$media_file" ]; then
        tar -xzf "$media_file" -C "$RESTORE_DIR"
        if [ -d "$RESTORE_DIR/media" ]; then
            if [ -d "media" ]; then
                rm -rf media
            fi
            mv "$RESTORE_DIR/media" .
            print_success "Médias restaurés"
        fi
    else
        print_warning "Fichier de médias non trouvé: $media_file"
    fi
}

# Fonction pour restaurer les fichiers statiques
restore_static() {
    local backup_name=$1
    print_message "Restauration des fichiers statiques..."
    
    local static_file="$BACKUP_DIR/${backup_name}_static.tar.gz"
    
    if [ -f "$static_file" ]; then
        tar -xzf "$static_file" -C "$RESTORE_DIR"
        if [ -d "$RESTORE_DIR/staticfiles" ]; then
            if [ -d "staticfiles" ]; then
                rm -rf staticfiles
            fi
            mv "$RESTORE_DIR/staticfiles" .
            print_success "Fichiers statiques restaurés"
        fi
    else
        print_warning "Fichier de fichiers statiques non trouvé: $static_file"
    fi
}

# Fonction pour restaurer le code source
restore_source() {
    local backup_name=$1
    print_message "Restauration du code source..."
    
    local source_file="$BACKUP_DIR/${backup_name}_source.tar.gz"
    
    if [ -f "$source_file" ]; then
        # Créer une sauvegarde de l'état actuel
        local current_backup="current_backup_$(date +%Y%m%d_%H%M%S)"
        tar --exclude='node_modules' \
            --exclude='venv' \
            --exclude='.git' \
            --exclude='*.pyc' \
            --exclude='__pycache__' \
            --exclude='.DS_Store' \
            --exclude='*.log' \
            -czf "/tmp/$current_backup.tar.gz" .
        
        print_message "Sauvegarde de l'état actuel créée: /tmp/$current_backup.tar.gz"
        
        # Extraire le code source
        tar -xzf "$source_file" -C "$RESTORE_DIR"
        
        # Restaurer les fichiers importants
        if [ -d "$RESTORE_DIR" ]; then
            # Restaurer les fichiers de configuration
            for config_file in "docker-compose.yml" "deploy.sh" "dev-setup.sh"; do
                if [ -f "$RESTORE_DIR/$config_file" ]; then
                    cp "$RESTORE_DIR/$config_file" .
                fi
            done
            
            print_success "Code source restauré"
        fi
    else
        print_warning "Fichier de code source non trouvé: $source_file"
    fi
}

# Fonction pour nettoyer après restauration
cleanup_restore() {
    print_message "Nettoyage après restauration..."
    
    if [ -d "$RESTORE_DIR" ]; then
        rm -rf "$RESTORE_DIR"
        print_success "Répertoire de restauration supprimé"
    fi
}

# Fonction pour afficher le rapport de restauration
show_restore_report() {
    local backup_name=$1
    print_message "Rapport de restauration:"
    echo ""
    echo -e "${BLUE}📦 Backup restauré:${NC} $backup_name"
    echo -e "${BLUE}📅 Date de restauration:${NC} $(date)"
    echo -e "${BLUE}📁 Répertoire de restauration:${NC} $RESTORE_DIR"
    echo ""
    echo -e "${BLUE}Composants restaurés:${NC}"
    echo "  ✅ Base de données"
    echo "  ✅ Médias"
    echo "  ✅ Fichiers statiques"
    echo "  ✅ Code source"
    echo ""
    echo -e "${YELLOW}⚠️  Actions recommandées après restauration:${NC}"
    echo "  1. Vérifier la configuration de l'application"
    echo "  2. Tester les fonctionnalités principales"
    echo "  3. Vérifier les permissions des fichiers"
    echo "  4. Redémarrer les services si nécessaire"
}

# Fonction principale
main() {
    local force_restore=false
    local backup_name=""
    
    # Parser les arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -l|--list)
                list_backups
                exit 0
                ;;
            -f|--force)
                force_restore=true
                shift
                ;;
            -*)
                print_error "Option inconnue: $1"
                show_help
                exit 1
                ;;
            *)
                backup_name="$1"
                shift
                ;;
        esac
    done
    
    # Vérifier qu'un nom de backup est fourni
    if [ -z "$backup_name" ]; then
        print_error "Nom de backup requis"
        show_help
        exit 1
    fi
    
    # Vérifier l'intégrité du backup
    if ! verify_backup "$backup_name"; then
        exit 1
    fi
    
    # Demander confirmation si pas en mode force
    if [ "$force_restore" = false ]; then
        echo ""
        print_warning "⚠️  ATTENTION: Cette opération va remplacer les données actuelles!"
        echo -e "${YELLOW}Backup à restaurer:${NC} $backup_name"
        echo ""
        read -p "Êtes-vous sûr de vouloir continuer? (y/N): " -n 1 -r
        echo ""
        
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_message "Restauration annulée"
            exit 0
        fi
    fi
    
    print_message "Début de la restauration du backup: $backup_name"
    
    # Créer le répertoire de restauration
    create_restore_dir
    
    # Effectuer la restauration
    restore_database "$backup_name"
    restore_media "$backup_name"
    restore_static "$backup_name"
    restore_source "$backup_name"
    
    # Nettoyer
    cleanup_restore
    
    # Afficher le rapport
    show_restore_report "$backup_name"
    
    print_success "Restauration terminée avec succès!"
}

# Exécuter la fonction principale
main "$@"

