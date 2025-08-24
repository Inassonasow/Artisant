#!/bin/sh

# Script d'entrée Docker pour le frontend Artisanat Sénégalais
set -e

# Fonction pour afficher les messages
print_message() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $1"
}

# Fonction pour vérifier la configuration
check_config() {
    print_message "Vérification de la configuration..."
    
    # Vérifier les variables d'environnement
    if [ -z "$API_BASE_URL" ]; then
        print_message "ATTENTION: API_BASE_URL non définie!"
        export API_BASE_URL="http://localhost:8001/api"
    fi
    
    if [ -z "$NODE_ENV" ]; then
        export NODE_ENV="development"
    fi
    
    print_message "Configuration: NODE_ENV=$NODE_ENV, API_BASE_URL=$API_BASE_URL"
}

# Fonction pour installer les dépendances si nécessaire
install_dependencies() {
    print_message "Vérification des dépendances..."
    
    if [ ! -d "node_modules" ] || [ ! -f "node_modules/.package-lock.json" ]; then
        print_message "Installation des dépendances..."
        npm install
    else
        print_message "Dépendances déjà installées"
    fi
}

# Fonction pour construire l'application si nécessaire
build_application() {
    if [ "$NODE_ENV" = "production" ]; then
        print_message "Construction de l'application pour la production..."
        npm run build
    fi
}

# Fonction pour démarrer les services
start_services() {
    print_message "Démarrage des services..."
    
    case "$1" in
        "dev")
            print_message "Démarrage du serveur de développement..."
            exec npm run dev
            ;;
        "start")
            print_message "Démarrage du serveur de production..."
            exec npm start
            ;;
        "build")
            print_message "Construction de l'application..."
            exec npm run build
            ;;
        "preview")
            print_message "Prévisualisation de l'application construite..."
            exec npm run preview
            ;;
        "lint")
            print_message "Exécution du linting..."
            exec npm run lint
            ;;
        "format")
            print_message "Formatage du code..."
            exec npm run format
            ;;
        "test")
            print_message "Exécution des tests..."
            exec npm test
            ;;
        *)
            print_message "Commande non reconnue: $1"
            print_message "Commandes disponibles: dev, start, build, preview, lint, format, test"
            exit 1
            ;;
    esac
}

# Fonction principale
main() {
    print_message "Démarrage du frontend Artisanat Sénégalais..."
    
    # Vérifier la configuration
    check_config
    
    # Installer les dépendances si nécessaire
    install_dependencies
    
    # Construire l'application si nécessaire
    build_application
    
    # Démarrer les services
    if [ $# -eq 0 ]; then
        start_services "dev"
    else
        start_services "$1"
    fi
}

# Exécuter la fonction principale
main "$@"

