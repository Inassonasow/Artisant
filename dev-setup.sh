#!/bin/bash

# Script de configuration pour le développement local d'Artisanat Sénégalais
set -e

# Configuration
PROJECT_NAME="artisanat-senegal"
PYTHON_VERSION="3.11"
NODE_VERSION="18"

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

# Fonction pour vérifier le système d'exploitation
check_os() {
    print_message "Vérification du système d'exploitation..."
    
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="linux"
        print_success "Système Linux détecté"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        print_success "Système macOS détecté"
    elif [[ "$OSTYPE" == "msys" ]] || [[ "$OSTYPE" == "cygwin" ]]; then
        OS="windows"
        print_success "Système Windows détecté"
    else
        print_error "Système d'exploitation non supporté: $OSTYPE"
        exit 1
    fi
}

# Fonction pour vérifier et installer Python
setup_python() {
    print_message "Configuration de Python..."
    
    # Vérifier si Python est installé
    if command -v python3 &> /dev/null; then
        PYTHON_VERSION_INSTALLED=$(python3 --version | cut -d' ' -f2 | cut -d'.' -f1,2)
        print_success "Python $PYTHON_VERSION_INSTALLED détecté"
    else
        print_warning "Python n'est pas installé"
        
        case $OS in
            "linux")
                print_message "Installation de Python via apt..."
                sudo apt-get update
                sudo apt-get install -y python3 python3-pip python3-venv
                ;;
            "macos")
                print_message "Installation de Python via Homebrew..."
                if ! command -v brew &> /dev/null; then
                    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
                fi
                brew install python@3.11
                ;;
            "windows")
                print_error "Veuillez installer Python depuis https://python.org"
                exit 1
                ;;
        esac
    fi
    
    # Créer l'environnement virtuel
    if [ ! -d "venv" ]; then
        print_message "Création de l'environnement virtuel Python..."
        python3 -m venv venv
        print_success "Environnement virtuel créé"
    fi
    
    # Activer l'environnement virtuel
    source venv/bin/activate
    
    # Mettre à jour pip
    pip install --upgrade pip
    
    print_success "Python configuré"
}

# Fonction pour vérifier et installer Node.js
setup_nodejs() {
    print_message "Configuration de Node.js..."
    
    # Vérifier si Node.js est installé
    if command -v node &> /dev/null; then
        NODE_VERSION_INSTALLED=$(node --version | cut -d'v' -f2 | cut -d'.' -f1)
        print_success "Node.js v$NODE_VERSION_INSTALLED détecté"
    else
        print_warning "Node.js n'est pas installé"
        
        case $OS in
            "linux")
                print_message "Installation de Node.js via nvm..."
                if [ ! -d "$HOME/.nvm" ]; then
                    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
                    export NVM_DIR="$HOME/.nvm"
                    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
                fi
                nvm install $NODE_VERSION
                nvm use $NODE_VERSION
                ;;
            "macos")
                print_message "Installation de Node.js via Homebrew..."
                brew install node@$NODE_VERSION
                ;;
            "windows")
                print_error "Veuillez installer Node.js depuis https://nodejs.org"
                exit 1
                ;;
        esac
    fi
    
    print_success "Node.js configuré"
}

# Fonction pour installer les dépendances Python
install_python_dependencies() {
    print_message "Installation des dépendances Python..."
    
    # Activer l'environnement virtuel
    source venv/bin/activate
    
    # Installer les dépendances
    cd backend
    pip install -r requirements.txt
    cd ..
    
    print_success "Dépendances Python installées"
}

# Fonction pour installer les dépendances Node.js
install_nodejs_dependencies() {
    print_message "Installation des dépendances Node.js..."
    
    cd frontend
    npm install
    cd ..
    
    print_success "Dépendances Node.js installées"
}

# Fonction pour configurer la base de données
setup_database() {
    print_message "Configuration de la base de données..."
    
    # Activer l'environnement virtuel
    source venv/bin/activate
    
    cd backend
    
    # Créer la base de données SQLite
    python manage.py makemigrations
    python manage.py migrate
    
    # Créer un superuser
    echo "from django.contrib.auth.models import User; User.objects.create_superuser('admin', 'admin@artisanat-senegal.com', 'admin123') if not User.objects.filter(username='admin').exists() else None" | python manage.py shell
    
    # Charger les fixtures
    python manage.py loaddata fixtures/*.json
    
    cd ..
    
    print_success "Base de données configurée"
}

# Fonction pour configurer l'environnement
setup_environment() {
    print_message "Configuration de l'environnement..."
    
    # Copier la configuration de développement
    if [ -f "backend/artisanat_api/local_settings.py.example" ]; then
        cp backend/artisanat_api/local_settings.py.example backend/artisanat_api/local_settings.py
    fi
    
    # Créer le fichier .env pour le frontend
    if [ ! -f "frontend/.env" ]; then
        cp frontend/config.env.example frontend/.env
    fi
    
    print_success "Environnement configuré"
}

# Fonction pour démarrer les services
start_services() {
    print_message "Démarrage des services..."
    
    # Démarrer le backend Django
    print_message "Démarrage du backend Django..."
    cd backend
    source ../venv/bin/activate
    python manage.py runserver 8001 &
    BACKEND_PID=$!
    cd ..
    
    # Démarrer le frontend
    print_message "Démarrage du frontend..."
    cd frontend
    npm run dev &
    FRONTEND_PID=$!
    cd ..
    
    # Attendre que les services soient prêts
    sleep 5
    
    print_success "Services démarrés"
    print_message "Backend Django: http://localhost:8001"
    print_message "Frontend: http://localhost:8000"
    print_message "Admin Django: http://localhost:8001/admin"
    print_message "Identifiants admin: admin / admin123"
    
    # Fonction pour arrêter les services
    cleanup_on_exit() {
        print_message "Arrêt des services..."
        kill $BACKEND_PID 2>/dev/null || true
        kill $FRONTEND_PID 2>/dev/null || true
        exit 0
    }
    
    # Capturer le signal d'interruption
    trap cleanup_on_exit INT TERM
    
    # Attendre que l'utilisateur arrête les services
    print_message "Appuyez sur Ctrl+C pour arrêter les services..."
    wait
}

# Fonction pour vérifier la santé des services
check_health() {
    print_message "Vérification de la santé des services..."
    
    # Vérifier le backend
    if curl -f http://localhost:8001/api/ >/dev/null 2>&1; then
        print_success "Backend opérationnel"
    else
        print_warning "Backend non accessible"
    fi
    
    # Vérifier le frontend
    if curl -f http://localhost:8000/ >/dev/null 2>&1; then
        print_success "Frontend opérationnel"
    else
        print_warning "Frontend non accessible"
    fi
    
    print_success "Vérification de santé terminée"
}

# Fonction pour arrêter les services
stop_services() {
    print_message "Arrêt des services..."
    
    # Arrêter les processus Python
    pkill -f "python manage.py runserver" || true
    
    # Arrêter les processus Node.js
    pkill -f "npm run dev" || true
    
    print_success "Services arrêtés"
}

# Fonction pour nettoyer l'environnement
cleanup() {
    print_message "Nettoyage de l'environnement..."
    
    # Arrêter les services
    stop_services
    
    # Supprimer l'environnement virtuel
    if [ -d "venv" ]; then
        rm -rf venv
        print_success "Environnement virtuel supprimé"
    fi
    
    # Supprimer node_modules
    if [ -d "frontend/node_modules" ]; then
        rm -rf frontend/node_modules
        print_success "node_modules supprimé"
    fi
    
    # Supprimer la base de données SQLite
    if [ -f "backend/db.sqlite3" ]; then
        rm backend/db.sqlite3
        print_success "Base de données supprimée"
    fi
    
    print_success "Environnement nettoyé"
}

# Fonction pour afficher l'aide
show_help() {
    echo "Script de configuration pour le développement local d'Artisanat Sénégalais"
    echo ""
    echo "Usage: $0 [COMMANDE]"
    echo ""
    echo "Commandes:"
    echo "  setup      Configurer l'environnement de développement (défaut)"
    echo "  start      Démarrer les services"
    echo "  stop       Arrêter les services"
    echo "  health     Vérifier la santé des services"
    echo "  cleanup    Nettoyer l'environnement"
    echo "  help       Afficher cette aide"
    echo ""
    echo "Exemples:"
    echo "  $0         # Configurer l'environnement"
    echo "  $0 start   # Démarrer les services"
    echo "  $0 cleanup # Nettoyer l'environnement"
}

# Fonction principale
main() {
    local command=${1:-setup}
    
    case $command in
        "setup")
            check_os
            setup_python
            setup_nodejs
            setup_environment
            install_python_dependencies
            install_nodejs_dependencies
            setup_database
            print_success "Configuration terminée avec succès!"
            print_message "Utilisez '$0 start' pour démarrer les services"
            ;;
        "start")
            start_services
            ;;
        "stop")
            stop_services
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

