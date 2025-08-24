#!/bin/bash

# Script de maintenance pour Artisanat Sénégalais
set -e

# Configuration
MAINTENANCE_FILE="/tmp/maintenance_mode"
MAINTENANCE_MESSAGE="Site en maintenance. Veuillez revenir plus tard."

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
    echo "Script de maintenance pour Artisanat Sénégalais"
    echo ""
    echo "Usage: $0 [COMMANDE] [OPTIONS]"
    echo ""
    echo "Commandes:"
    echo "  enable     Activer le mode maintenance"
    echo "  disable    Désactiver le mode maintenance"
    echo "  status     Afficher le statut du mode maintenance"
    echo "  help       Afficher cette aide"
    echo ""
    echo "Options:"
    echo "  -m, --message MESSAGE    Message de maintenance personnalisé"
    echo "  -t, --timeout SECONDS    Délai d'expiration automatique (en secondes)"
    echo ""
    echo "Exemples:"
    echo "  $0 enable"
    echo "  $0 enable -m 'Maintenance programmée'"
    echo "  $0 enable -t 3600"
    echo "  $0 disable"
    echo "  $0 status"
}

# Fonction pour activer le mode maintenance
enable_maintenance() {
    local message="$MAINTENANCE_MESSAGE"
    local timeout=""
    
    # Parser les options
    while [[ $# -gt 0 ]]; do
        case $1 in
            -m|--message)
                message="$2"
                shift 2
                ;;
            -t|--timeout)
                timeout="$2"
                shift 2
                ;;
            *)
                shift
                ;;
        esac
    done
    
    print_message "Activation du mode maintenance..."
    
    # Créer le fichier de maintenance
    cat > "$MAINTENANCE_FILE" << EOF
MAINTENANCE_ENABLED=true
MAINTENANCE_START=$(date -Iseconds)
MAINTENANCE_MESSAGE="$message"
MAINTENANCE_TIMEOUT="$timeout"
EOF
    
    # Configurer Nginx si disponible
    if command -v nginx &> /dev/null; then
        print_message "Configuration de Nginx..."
        
        # Créer la configuration de maintenance
        cat > /etc/nginx/sites-available/maintenance << EOF
server {
    listen 80;
    server_name _;
    
    location / {
        return 503;
        add_header Content-Type text/html;
        add_header Retry-After 300;
    }
    
    location = /maintenance.html {
        root /var/www/html;
        internal;
    }
}
EOF
        
        # Créer la page de maintenance
        mkdir -p /var/www/html
        cat > /var/www/html/maintenance.html << EOF
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Site en maintenance - Artisanat Sénégalais</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            text-align: center;
            padding: 50px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            margin: 0;
        }
        .container {
            max-width: 600px;
            margin: 0 auto;
            background: rgba(255, 255, 255, 0.1);
            padding: 40px;
            border-radius: 20px;
            backdrop-filter: blur(10px);
        }
        h1 {
            font-size: 2.5em;
            margin-bottom: 20px;
        }
        p {
            font-size: 1.2em;
            line-height: 1.6;
            margin-bottom: 30px;
        }
        .icon {
            font-size: 4em;
            margin-bottom: 20px;
        }
        .progress {
            width: 100%;
            height: 20px;
            background: rgba(255, 255, 255, 0.2);
            border-radius: 10px;
            overflow: hidden;
            margin: 20px 0;
        }
        .progress-bar {
            height: 100%;
            background: linear-gradient(90deg, #4CAF50, #45a049);
            width: 0%;
            transition: width 0.3s ease;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="icon">🔧</div>
        <h1>Site en maintenance</h1>
        <p>$message</p>
        <p>Nous travaillons actuellement pour améliorer votre expérience. Merci de votre patience.</p>
        <div class="progress">
            <div class="progress-bar" id="progress"></div>
        </div>
        <p id="countdown">Temps estimé: En cours de calcul...</p>
    </div>
    
    <script>
        // Animation de la barre de progression
        let progress = 0;
        const progressBar = document.getElementById('progress');
        const countdown = document.getElementById('countdown');
        
        function updateProgress() {
            progress += Math.random() * 2;
            if (progress > 100) progress = 100;
            progressBar.style.width = progress + '%';
            
            if (progress < 100) {
                setTimeout(updateProgress, 2000);
            }
        }
        
        updateProgress();
        
        // Compteur à rebours si un timeout est défini
        const timeout = $timeout;
        if (timeout && timeout > 0) {
            let remaining = timeout;
            const timer = setInterval(() => {
                remaining--;
                const minutes = Math.floor(remaining / 60);
                const seconds = remaining % 60;
                countdown.textContent = \`Temps restant: \${minutes}m \${seconds}s\`;
                
                if (remaining <= 0) {
                    clearInterval(timer);
                    countdown.textContent = 'Maintenance terminée!';
                    setTimeout(() => {
                        window.location.reload();
                    }, 2000);
                }
            }, 1000);
        }
    </script>
</body>
</html>
EOF
        
        # Activer le site de maintenance
        ln -sf /etc/nginx/sites-available/maintenance /etc/nginx/sites-enabled/
        nginx -t && systemctl reload nginx
        
        print_success "Nginx configuré pour la maintenance"
    fi
    
    # Configurer Django si disponible
    if [ -f "backend/manage.py" ]; then
        print_message "Configuration de Django..."
        
        # Créer un fichier de configuration temporaire
        cat > backend/maintenance_settings.py << EOF
from .local_settings import *

MAINTENANCE_MODE = True
MAINTENANCE_MESSAGE = "$message"
MAINTENANCE_ALLOWED_IPS = ['127.0.0.1', '::1']
EOF
        
        print_success "Django configuré pour la maintenance"
    fi
    
    print_success "Mode maintenance activé"
    print_message "Message: $message"
    
    if [ -n "$timeout" ]; then
        print_message "Expiration automatique dans $timeout secondes"
        
        # Programmer la désactivation automatique
        (
            sleep "$timeout"
            "$0" disable
        ) &
    fi
}

# Fonction pour désactiver le mode maintenance
disable_maintenance() {
    print_message "Désactivation du mode maintenance..."
    
    # Supprimer le fichier de maintenance
    if [ -f "$MAINTENANCE_FILE" ]; then
        rm "$MAINTENANCE_FILE"
        print_success "Fichier de maintenance supprimé"
    fi
    
    # Restaurer Nginx si configuré
    if [ -L "/etc/nginx/sites-enabled/maintenance" ]; then
        print_message "Restauration de Nginx..."
        
        rm /etc/nginx/sites-enabled/maintenance
        nginx -t && systemctl reload nginx
        
        print_success "Nginx restauré"
    fi
    
    # Restaurer Django si configuré
    if [ -f "backend/maintenance_settings.py" ]; then
        print_message "Restauration de Django..."
        
        rm backend/maintenance_settings.py
        
        print_success "Django restauré"
    fi
    
    print_success "Mode maintenance désactivé"
}

# Fonction pour afficher le statut
show_status() {
    if [ -f "$MAINTENANCE_FILE" ]; then
        print_message "Mode maintenance: ACTIF"
        echo ""
        
        # Lire les informations du fichier
        source "$MAINTENANCE_FILE"
        
        echo -e "${BLUE}Début:${NC} $MAINTENANCE_START"
        echo -e "${BLUE}Message:${NC} $MAINTENANCE_MESSAGE"
        
        if [ -n "$MAINTENANCE_TIMEOUT" ]; then
            echo -e "${BLUE}Expiration:${NC} $MAINTENANCE_TIMEOUT secondes"
            
            # Calculer le temps restant
            local start_time=$(date -d "$MAINTENANCE_START" +%s)
            local current_time=$(date +%s)
            local elapsed=$((current_time - start_time))
            local remaining=$((MAINTENANCE_TIMEOUT - elapsed))
            
            if [ $remaining -gt 0 ]; then
                local minutes=$((remaining / 60))
                local seconds=$((remaining % 60))
                echo -e "${BLUE}Temps restant:${NC} ${minutes}m ${seconds}s"
            else
                echo -e "${YELLOW}⚠️  Expiré${NC}"
            fi
        fi
    else
        print_message "Mode maintenance: INACTIF"
    fi
}

# Fonction principale
main() {
    local command=${1:-help}
    
    case $command in
        "enable")
            enable_maintenance "${@:2}"
            ;;
        "disable")
            disable_maintenance
            ;;
        "status")
            show_status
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

