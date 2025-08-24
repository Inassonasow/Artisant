#!/bin/bash

# Script de backup automatique pour Artisanat Sénégalais
set -e

# Configuration
BACKUP_DIR="/backups/artisanat-senegal"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="artisanat-senegal_$DATE"
RETENTION_DAYS=30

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

# Fonction pour créer le répertoire de backup
create_backup_dir() {
    print_message "Création du répertoire de backup..."
    mkdir -p "$BACKUP_DIR"
    print_success "Répertoire de backup créé: $BACKUP_DIR"
}

# Fonction pour sauvegarder la base de données
backup_database() {
    print_message "Sauvegarde de la base de données..."
    
    if [ -n "$DB_HOST" ]; then
        # PostgreSQL
        pg_dump -h "$DB_HOST" -U "$DB_USER" -d "$DB_NAME" > "$BACKUP_DIR/${BACKUP_NAME}_db.sql"
        print_success "Base de données sauvegardée: ${BACKUP_NAME}_db.sql"
    else
        # SQLite
        if [ -f "backend/db.sqlite3" ]; then
            cp backend/db.sqlite3 "$BACKUP_DIR/${BACKUP_NAME}_db.sqlite3"
            print_success "Base de données SQLite sauvegardée: ${BACKUP_NAME}_db.sqlite3"
        fi
    fi
}

# Fonction pour sauvegarder les médias
backup_media() {
    print_message "Sauvegarde des médias..."
    
    if [ -d "media" ]; then
        tar -czf "$BACKUP_DIR/${BACKUP_NAME}_media.tar.gz" media/
        print_success "Médias sauvegardés: ${BACKUP_NAME}_media.tar.gz"
    fi
}

# Fonction pour sauvegarder les fichiers statiques
backup_static() {
    print_message "Sauvegarde des fichiers statiques..."
    
    if [ -d "staticfiles" ]; then
        tar -czf "$BACKUP_DIR/${BACKUP_NAME}_static.tar.gz" staticfiles/
        print_success "Fichiers statiques sauvegardés: ${BACKUP_NAME}_static.tar.gz"
    fi
}

# Fonction pour sauvegarder le code source
backup_source() {
    print_message "Sauvegarde du code source..."
    
    # Exclure les fichiers non nécessaires
    tar --exclude='node_modules' \
        --exclude='venv' \
        --exclude='.git' \
        --exclude='*.pyc' \
        --exclude='__pycache__' \
        --exclude='.DS_Store' \
        --exclude='*.log' \
        -czf "$BACKUP_DIR/${BACKUP_NAME}_source.tar.gz" .
    
    print_success "Code source sauvegardé: ${BACKUP_NAME}_source.tar.gz"
}

# Fonction pour créer un fichier de métadonnées
create_metadata() {
    print_message "Création des métadonnées..."
    
    cat > "$BACKUP_DIR/${BACKUP_NAME}_metadata.json" << EOF
{
    "backup_date": "$(date -Iseconds)",
    "backup_name": "$BACKUP_NAME",
    "version": "1.0.0",
    "components": [
        "database",
        "media",
        "static",
        "source"
    ],
    "size": {
        "database": "$(du -h "$BACKUP_DIR/${BACKUP_NAME}_db.sql" 2>/dev/null | cut -f1 || echo 'N/A')",
        "media": "$(du -h "$BACKUP_DIR/${BACKUP_NAME}_media.tar.gz" 2>/dev/null | cut -f1 || echo 'N/A')",
        "static": "$(du -h "$BACKUP_DIR/${BACKUP_NAME}_static.tar.gz" 2>/dev/null | cut -f1 || echo 'N/A')",
        "source": "$(du -h "$BACKUP_DIR/${BACKUP_NAME}_source.tar.gz" 2>/dev/null | cut -f1 || echo 'N/A')"
    },
    "total_size": "$(du -sh "$BACKUP_DIR/${BACKUP_NAME}_*" 2>/dev/null | tail -1 | cut -f1 || echo 'N/A')"
}
EOF
    
    print_success "Métadonnées créées: ${BACKUP_NAME}_metadata.json"
}

# Fonction pour nettoyer les anciens backups
cleanup_old_backups() {
    print_message "Nettoyage des anciens backups..."
    
    find "$BACKUP_DIR" -name "artisanat-senegal_*" -type f -mtime +$RETENTION_DAYS -delete
    
    print_success "Anciens backups supprimés (plus de $RETENTION_DAYS jours)"
}

# Fonction pour vérifier l'intégrité des backups
verify_backups() {
    print_message "Vérification de l'intégrité des backups..."
    
    local backup_files=(
        "${BACKUP_NAME}_db.sql"
        "${BACKUP_NAME}_media.tar.gz"
        "${BACKUP_NAME}_static.tar.gz"
        "${BACKUP_NAME}_source.tar.gz"
        "${BACKUP_NAME}_metadata.json"
    )
    
    for file in "${backup_files[@]}"; do
        if [ -f "$BACKUP_DIR/$file" ]; then
            print_success "✅ $file"
        else
            print_warning "⚠️  $file manquant"
        fi
    done
}

# Fonction pour afficher le rapport de backup
show_backup_report() {
    print_message "Rapport de backup:"
    echo ""
    echo -e "${BLUE}📁 Répertoire de backup:${NC} $BACKUP_DIR"
    echo -e "${BLUE}📅 Date du backup:${NC} $(date)"
    echo -e "${BLUE}🏷️  Nom du backup:${NC} $BACKUP_NAME"
    echo -e "${BLUE}💾 Taille totale:${NC} $(du -sh "$BACKUP_DIR/${BACKUP_NAME}_*" 2>/dev/null | tail -1 | cut -f1 || echo 'N/A')"
    echo ""
    echo -e "${BLUE}Fichiers créés:${NC}"
    ls -lh "$BACKUP_DIR/${BACKUP_NAME}_*" 2>/dev/null || echo "Aucun fichier trouvé"
}

# Fonction principale
main() {
    print_message "Début du backup automatique d'Artisanat Sénégalais..."
    
    # Créer le répertoire de backup
    create_backup_dir
    
    # Effectuer les sauvegardes
    backup_database
    backup_media
    backup_static
    backup_source
    
    # Créer les métadonnées
    create_metadata
    
    # Nettoyer les anciens backups
    cleanup_old_backups
    
    # Vérifier l'intégrité
    verify_backups
    
    # Afficher le rapport
    show_backup_report
    
    print_success "Backup terminé avec succès!"
}

# Exécuter la fonction principale
main "$@"

