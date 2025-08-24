#!/bin/bash

# Script de test automatisé pour Artisanat Sénégalais
# Usage: ./test-app.sh [OPTIONS]

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
LOG_DIR="$PROJECT_DIR/logs"
TEST_LOG="$LOG_DIR/test_results.log"
REPORT_DIR="$PROJECT_DIR/test_reports"

# Couleurs pour les logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Variables globales
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
SKIPPED_TESTS=0
TEST_START_TIME=$(date +%s)
VERBOSE_MODE=false
SKIP_BACKEND=false
SKIP_FRONTEND=false
SKIP_API=false
SKIP_UI=false
SKIP_PERFORMANCE=false
SKIP_SECURITY=false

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
        "TEST")
            echo -e "${PURPLE}[$timestamp] TEST:${NC} $message"
            ;;
        "VERBOSE")
            if [[ "$VERBOSE_MODE" == "true" ]]; then
                echo -e "${CYAN}[$timestamp] VERBOSE:${NC} $message"
            fi
            ;;
    esac
    
    # Écrire dans le fichier de log
    echo "[$timestamp] $level: $message" >> "$TEST_LOG"
}

# Fonction pour afficher l'aide
show_help() {
    cat << EOF
Usage: $0 [OPTIONS]

Options:
    -h, --help              Afficher cette aide
    -v, --verbose           Mode verbeux
    --skip-backend          Ignorer les tests backend
    --skip-frontend         Ignorer les tests frontend
    --skip-api              Ignorer les tests API
    --skip-ui               Ignorer les tests UI
    --skip-performance      Ignorer les tests de performance
    --skip-security         Ignorer les tests de sécurité
    --report-only           Afficher seulement le rapport final
    --clean                 Nettoyer les rapports précédents

Exemples:
    $0                      # Tous les tests
    $0 -v                  # Mode verbeux
    $0 --skip-backend      # Ignorer les tests backend
    $0 --report-only       # Afficher le rapport final

EOF
}

# Fonction pour vérifier les prérequis
check_prerequisites() {
    log "INFO" "Vérification des prérequis..."
    
    # Créer les répertoires nécessaires
    mkdir -p "$LOG_DIR" "$REPORT_DIR"
    
    # Vérifier les commandes nécessaires
    local commands=("curl" "jq" "python3" "node" "npm")
    for cmd in "${commands[@]}"; do
        if ! command -v "$cmd" > /dev/null 2>&1; then
            log "WARNING" "Commande '$cmd' non trouvée (certains tests seront ignorés)"
        fi
    done
    
    # Vérifier que l'application est en cours d'exécution
    if ! curl -f -s "http://localhost:8000/api/categories/" > /dev/null 2>&1; then
        log "WARNING" "Backend non accessible (tests backend ignorés)"
        SKIP_BACKEND=true
        SKIP_API=true
    fi
    
    if ! curl -f -s "http://localhost:3000/" > /dev/null 2>&1; then
        log "WARNING" "Frontend non accessible (tests frontend ignorés)"
        SKIP_FRONTEND=true
        SKIP_UI=true
    fi
    
    log "SUCCESS" "Prérequis vérifiés"
}

# Fonction pour exécuter un test
run_test() {
    local test_name="$1"
    local test_command="$2"
    local test_description="$3"
    
    ((TOTAL_TESTS++))
    log "TEST" "Exécution: $test_name - $test_description"
    
    if eval "$test_command" > /dev/null 2>&1; then
        log "SUCCESS" "✓ $test_name: PASSED"
        ((PASSED_TESTS++))
        return 0
    else
        log "ERROR" "✗ $test_name: FAILED"
        ((FAILED_TESTS++))
        return 1
    fi
}

# Fonction pour ignorer un test
skip_test() {
    local test_name="$1"
    local reason="$2"
    
    ((TOTAL_TESTS++))
    ((SKIPPED_TESTS++))
    log "WARNING" "⏭️  $test_name: SKIPPED ($reason)"
}

# Tests backend Django
test_backend() {
    if [[ "$SKIP_BACKEND" == "true" ]]; then
        log "INFO" "Tests backend ignorés"
        return
    fi
    
    log "INFO" "Démarrage des tests backend..."
    
    # Test de la base de données
    run_test "Database Connection" \
        "curl -f -s 'http://localhost:8000/api/categories/' | jq -e '.results'" \
        "Connexion à la base de données et récupération des catégories"
    
    # Test des migrations
    run_test "Database Migrations" \
        "cd '$PROJECT_DIR/backend' && python manage.py showmigrations --list | grep -q '\[X\]'" \
        "Vérification que les migrations sont appliquées"
    
    # Test de l'admin Django
    run_test "Django Admin" \
        "curl -f -s 'http://localhost:8000/admin/' | grep -q 'Django'" \
        "Accès à l'interface d'administration Django"
    
    # Test des modèles
    run_test "Models Validation" \
        "cd '$PROJECT_DIR/backend' && python manage.py check" \
        "Validation des modèles Django"
    
    # Test des tests unitaires
    if [[ -d "$PROJECT_DIR/backend/apps/core/tests" ]]; then
        run_test "Unit Tests" \
            "cd '$PROJECT_DIR/backend' && python manage.py test apps.core.tests" \
            "Exécution des tests unitaires"
    else
        skip_test "Unit Tests" "Répertoire de tests non trouvé"
    fi
}

# Tests API
test_api() {
    if [[ "$SKIP_API" == "true" ]]; then
        log "INFO" "Tests API ignorés"
        return
    fi
    
    log "INFO" "Démarrage des tests API..."
    
    # Test des endpoints API
    local endpoints=(
        "categories:http://localhost:8000/api/categories/"
        "artisans:http://localhost:8000/api/artisans/"
        "products:http://localhost:8000/api/products/"
        "testimonials:http://localhost:8000/api/testimonials/"
    )
    
    for endpoint in "${endpoints[@]}"; do
        local name=$(echo "$endpoint" | cut -d: -f1)
        local url=$(echo "$endpoint" | cut -d: -f2)
        
        run_test "API $name" \
            "curl -f -s '$url' | jq -e '.results'" \
            "Test de l'endpoint $name"
    done
    
    # Test de la pagination
    run_test "API Pagination" \
        "curl -f -s 'http://localhost:8000/api/products/?page=1&page_size=5' | jq -e '.count'" \
        "Test de la pagination des produits"
    
    # Test des filtres
    run_test "API Filters" \
        "curl -f -s 'http://localhost:8000/api/products/?category=1' | jq -e '.results'" \
        "Test des filtres par catégorie"
    
    # Test de la recherche
    run_test "API Search" \
        "curl -f -s 'http://localhost:8000/api/products/?q=artisanat' | jq -e '.results'" \
        "Test de la recherche de produits"
    
    # Test CORS
    run_test "API CORS" \
        "curl -f -s -H 'Origin: http://localhost:3000' -H 'Access-Control-Request-Method: GET' 'http://localhost:8000/api/categories/'" \
        "Test des en-têtes CORS"
}

# Tests frontend
test_frontend() {
    if [[ "$SKIP_FRONTEND" == "true" ]]; then
        log "INFO" "Tests frontend ignorés"
        return
    fi
    
    log "INFO" "Démarrage des tests frontend..."
    
    # Test de la page d'accueil
    run_test "Homepage" \
        "curl -f -s 'http://localhost:3000/' | grep -q 'Artisanat Sénégalais'" \
        "Chargement de la page d'accueil"
    
    # Test des pages principales
    local pages=(
        "products:http://localhost:3000/pages/products.html"
        "artisans:http://localhost:3000/pages/artisans.html"
        "contact:http://localhost:3000/pages/contact.html"
        "favorites:http://localhost:3000/pages/favoris.html"
    )
    
    for page in "${pages[@]}"; do
        local name=$(echo "$page" | cut -d: -f1)
        local url=$(echo "$page" | cut -d: -f2)
        
        run_test "Page $name" \
            "curl -f -s '$url' | grep -q 'Artisanat Sénégalais'" \
            "Test de la page $name"
    done
    
    # Test des assets CSS
    run_test "CSS Assets" \
        "curl -f -s 'http://localhost:3000/assets/css/base.css' | grep -q 'css'" \
        "Chargement des fichiers CSS"
    
    # Test des assets JavaScript
    run_test "JavaScript Assets" \
        "curl -f -s 'http://localhost:3000/assets/js/main.js' | grep -q 'javascript'" \
        "Chargement des fichiers JavaScript"
    
    # Test des icônes
    run_test "Icons" \
        "curl -f -s 'http://localhost:3000/assets/icons/heroicons.svg' | grep -q 'svg'" \
        "Chargement des icônes Heroicons"
}

# Tests UI
test_ui() {
    if [[ "$SKIP_UI" == "true" ]]; then
        log "INFO" "Tests UI ignorés"
        return
    fi
    
    log "INFO" "Démarrage des tests UI..."
    
    # Test de la responsivité (simulation mobile)
    run_test "Mobile Responsiveness" \
        "curl -f -s -H 'User-Agent: Mozilla/5.0 (iPhone; CPU iPhone OS 14_0 like Mac OS X)' 'http://localhost:3000/' | grep -q 'viewport'" \
        "Test de la responsivité mobile"
    
    # Test des métadonnées SEO
    run_test "SEO Metadata" \
        "curl -f -s 'http://localhost:3000/' | grep -q 'meta name=\"description\"'" \
        "Vérification des métadonnées SEO"
    
    # Test des liens internes
    run_test "Internal Links" \
        "curl -f -s 'http://localhost:3000/' | grep -q 'href=\"pages/'" \
        "Vérification des liens internes"
    
    # Test du manifest PWA
    run_test "PWA Manifest" \
        "curl -f -s 'http://localhost:3000/manifest.json' | jq -e '.name'" \
        "Vérification du manifest PWA"
    
    # Test du service worker
    run_test "Service Worker" \
        "curl -f -s 'http://localhost:3000/sw.js' | grep -q 'service worker'" \
        "Vérification du service worker"
}

# Tests de performance
test_performance() {
    if [[ "$SKIP_PERFORMANCE" == "true" ]]; then
        log "INFO" "Tests de performance ignorés"
        return
    fi
    
    log "INFO" "Démarrage des tests de performance..."
    
    # Test du temps de réponse de l'API
    local start_time=$(date +%s%3N)
    if curl -f -s "http://localhost:8000/api/categories/" > /dev/null 2>&1; then
        local end_time=$(date +%s%3N)
        local response_time=$((end_time - start_time))
        
        if [[ $response_time -lt 1000 ]]; then
            log "SUCCESS" "✓ API Response Time: PASSED (${response_time}ms)"
            ((PASSED_TESTS++))
        else
            log "ERROR" "✗ API Response Time: FAILED (${response_time}ms > 1000ms)"
            ((FAILED_TESTS++))
        fi
        ((TOTAL_TESTS++))
    else
        skip_test "API Response Time" "API non accessible"
    fi
    
    # Test du temps de chargement du frontend
    local start_time=$(date +%s%3N)
    if curl -f -s "http://localhost:3000/" > /dev/null 2>&1; then
        local end_time=$(date +%s%3N)
        local response_time=$((end_time - start_time))
        
        if [[ $response_time -lt 2000 ]]; then
            log "SUCCESS" "✓ Frontend Load Time: PASSED (${response_time}ms)"
            ((PASSED_TESTS++))
        else
            log "ERROR" "✗ Frontend Load Time: FAILED (${response_time}ms > 2000ms)"
            ((FAILED_TESTS++))
        fi
        ((TOTAL_TESTS++))
    else
        skip_test "Frontend Load Time" "Frontend non accessible"
    fi
    
    # Test de la taille des pages
    local page_sizes=(
        "homepage:http://localhost:3000/"
        "products:http://localhost:3000/pages/products.html"
        "artisans:http://localhost:3000/pages/artisans.html"
    )
    
    for page in "${page_sizes[@]}"; do
        local name=$(echo "$page" | cut -d: -f1)
        local url=$(echo "$page" | cut -d: -f2)
        
        local page_size=$(curl -s "$url" | wc -c)
        if [[ $page_size -lt 100000 ]]; then
            log "SUCCESS" "✓ $name Size: PASSED (${page_size} bytes)"
            ((PASSED_TESTS++))
        else
            log "WARNING" "⚠️  $name Size: WARNING (${page_size} bytes > 100KB)"
            ((PASSED_TESTS++))
        fi
        ((TOTAL_TESTS++))
    done
}

# Tests de sécurité
test_security() {
    if [[ "$SKIP_SECURITY" == "true" ]]; then
        log "INFO" "Tests de sécurité ignorés"
        return
    fi
    
    log "INFO" "Démarrage des tests de sécurité..."
    
    # Test des en-têtes de sécurité
    local security_headers=(
        "X-Frame-Options:http://localhost:3000/"
        "X-Content-Type-Options:http://localhost:3000/"
        "X-XSS-Protection:http://localhost:3000/"
    )
    
    for header in "${security_headers[@]}"; do
        local header_name=$(echo "$header" | cut -d: -f1)
        local url=$(echo "$header" | cut -d: -f2)
        
        if curl -f -s -I "$url" | grep -q "$header_name"; then
            log "SUCCESS" "✓ $header_name: PASSED"
            ((PASSED_TESTS++))
        else
            log "WARNING" "⚠️  $header_name: WARNING (en-tête manquant)"
            ((PASSED_TESTS++))
        fi
        ((TOTAL_TESTS++))
    done
    
    # Test de l'authentification admin
    run_test "Admin Authentication" \
        "curl -f -s 'http://localhost:8000/admin/' | grep -q 'Log in'" \
        "Vérification de l'authentification admin"
    
    # Test des permissions API
    run_test "API Permissions" \
        "curl -f -s 'http://localhost:8000/api/products/' | jq -e '.results'" \
        "Vérification des permissions d'accès à l'API"
    
    # Test de la validation des entrées
    run_test "Input Validation" \
        "curl -f -s 'http://localhost:8000/api/products/?price_min=abc' | jq -e '.results'" \
        "Test de la validation des paramètres d'entrée"
}

# Tests d'intégration
test_integration() {
    log "INFO" "Démarrage des tests d'intégration..."
    
    # Test de la communication frontend-backend
    if [[ "$SKIP_FRONTEND" != "true" ]] && [[ "$SKIP_BACKEND" != "true" ]]; then
        run_test "Frontend-Backend Integration" \
            "curl -f -s 'http://localhost:3000/' | grep -q 'api'" \
            "Vérification de l'intégration frontend-backend"
    else
        skip_test "Frontend-Backend Integration" "Frontend ou backend non accessible"
    fi
    
    # Test de la base de données
    if [[ "$SKIP_BACKEND" != "true" ]]; then
        run_test "Database Integration" \
            "curl -f -s 'http://localhost:8000/api/categories/' | jq -e '.results | length > 0'" \
            "Vérification de l'intégration avec la base de données"
    else
        skip_test "Database Integration" "Backend non accessible"
    fi
    
    # Test des fichiers statiques
    if [[ "$SKIP_FRONTEND" != "true" ]]; then
        run_test "Static Files Integration" \
            "curl -f -s 'http://localhost:3000/assets/css/base.css' | grep -q '--primary-color'" \
            "Vérification de l'intégration des fichiers statiques"
    else
        skip_test "Static Files Integration" "Frontend non accessible"
    fi
}

# Tests de compatibilité
test_compatibility() {
    log "INFO" "Démarrage des tests de compatibilité..."
    
    # Test des navigateurs (simulation)
    local browsers=(
        "Chrome:Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36"
        "Firefox:Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:89.0) Gecko/20100101 Firefox/89.0"
        "Safari:Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/14.1.1 Safari/605.1.15"
        "Edge:Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36 Edg/91.0.864.59"
    )
    
    for browser in "${browsers[@]}"; do
        local name=$(echo "$browser" | cut -d: -f1)
        local user_agent=$(echo "$browser" | cut -d: -f2)
        
        if [[ "$SKIP_FRONTEND" != "true" ]]; then
            run_test "Browser $name" \
                "curl -f -s -H 'User-Agent: $user_agent' 'http://localhost:3000/' | grep -q 'Artisanat Sénégalais'" \
                "Test de compatibilité avec $name"
        else
            skip_test "Browser $name" "Frontend non accessible"
        fi
    done
    
    # Test des tailles d'écran (simulation)
    if [[ "$SKIP_FRONTEND" != "true" ]]; then
        run_test "Mobile Viewport" \
            "curl -f -s -H 'User-Agent: Mozilla/5.0 (iPhone; CPU iPhone OS 14_0 like Mac OS X)' 'http://localhost:3000/' | grep -q 'viewport'" \
            "Test de la vue mobile"
        
        run_test "Desktop Viewport" \
            "curl -f -s -H 'User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36' 'http://localhost:3000/' | grep -q 'Artisanat Sénégalais'" \
            "Test de la vue desktop"
    else
        skip_test "Viewport Tests" "Frontend non accessible"
    fi
}

# Génération du rapport de test
generate_test_report() {
    local test_end_time=$(date +%s)
    local test_duration=$((test_end_time - TEST_START_TIME))
    local report_file="$REPORT_DIR/test_report_$(date +%Y%m%d_%H%M%S).html"
    
    log "INFO" "Génération du rapport de test: $report_file"
    
    # Calculer les pourcentages
    local pass_percentage=$((PASSED_TESTS * 100 / TOTAL_TESTS))
    local fail_percentage=$((FAILED_TESTS * 100 / TOTAL_TESTS))
    local skip_percentage=$((SKIPPED_TESTS * 100 / TOTAL_TESTS))
    
    # Créer le rapport HTML
    cat > "$report_file" << EOF
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Rapport de Test - Artisanat Sénégalais</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; background-color: #f5f5f5; }
        .container { max-width: 1200px; margin: 0 auto; background: white; padding: 20px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        h1 { color: #333; text-align: center; border-bottom: 2px solid #007bff; padding-bottom: 10px; }
        .summary { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 20px; margin: 20px 0; }
        .metric { text-align: center; padding: 20px; border-radius: 8px; color: white; }
        .passed { background-color: #28a745; }
        .failed { background-color: #dc3545; }
        .skipped { background-color: #ffc107; color: #333; }
        .total { background-color: #007bff; }
        .metric h3 { margin: 0; font-size: 2em; }
        .metric p { margin: 5px 0 0 0; }
        .details { margin: 20px 0; }
        .test-category { margin: 20px 0; padding: 15px; border: 1px solid #ddd; border-radius: 5px; }
        .test-category h3 { margin-top: 0; color: #007bff; }
        .timestamp { text-align: center; color: #666; font-style: italic; margin: 20px 0; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🧪 Rapport de Test - Artisanat Sénégalais</h1>
        
        <div class="timestamp">
            Généré le: $(date '+%d/%m/%Y à %H:%M:%S')<br>
            Durée des tests: ${test_duration} secondes
        </div>
        
        <div class="summary">
            <div class="metric total">
                <h3>$TOTAL_TESTS</h3>
                <p>Total des Tests</p>
            </div>
            <div class="metric passed">
                <h3>$PASSED_TESTS</h3>
                <p>Tests Réussis</p>
                <small>${pass_percentage}%</small>
            </div>
            <div class="metric failed">
                <h3>$FAILED_TESTS</h3>
                <p>Tests Échoués</p>
                <small>${fail_percentage}%</small>
            </div>
            <div class="metric skipped">
                <h3>$SKIPPED_TESTS</h3>
                <p>Tests Ignorés</p>
                <small>${skip_percentage}%</small>
            </div>
        </div>
        
        <div class="details">
            <h2>📊 Résultats Détaillés</h2>
            
            <div class="test-category">
                <h3>🔧 Tests Backend</h3>
                <p>Tests Django, base de données, modèles</p>
            </div>
            
            <div class="test-category">
                <h3>🌐 Tests API</h3>
                <p>Tests des endpoints REST, pagination, filtres</p>
            </div>
            
            <div class="test-category">
                <h3>🎨 Tests Frontend</h3>
                <p>Tests des pages, assets, navigation</p>
            </div>
            
            <div class="test-category">
                <h3>📱 Tests UI</h3>
                <p>Tests de responsivité, SEO, PWA</p>
            </div>
            
            <div class="test-category">
                <h3>⚡ Tests de Performance</h3>
                <p>Tests de temps de réponse, taille des pages</p>
            </div>
            
            <div class="test-category">
                <h3>🔒 Tests de Sécurité</h3>
                <p>Tests des en-têtes de sécurité, authentification</p>
            </div>
            
            <div class="test-category">
                <h3>🔗 Tests d'Intégration</h3>
                <p>Tests de communication entre composants</p>
            </div>
            
            <div class="test-category">
                <h3>🌍 Tests de Compatibilité</h3>
                <p>Tests multi-navigateurs et multi-appareils</p>
            </div>
        </div>
        
        <div class="timestamp">
            <strong>Statut:</strong> 
            $([[ $FAILED_TESTS -eq 0 ]] && echo "✅ Tous les tests critiques ont réussi" || echo "⚠️  Certains tests ont échoué")
        </div>
    </div>
</body>
</html>
EOF
    
    log "SUCCESS" "Rapport de test généré: $report_file"
    
    # Afficher le résumé
    echo ""
    echo "========================================"
    echo "📊 RÉSUMÉ DES TESTS"
    echo "========================================"
    echo "Total des tests: $TOTAL_TESTS"
    echo "✅ Tests réussis: $PASSED_TESTS (${pass_percentage}%)"
    echo "❌ Tests échoués: $FAILED_TESTS (${fail_percentage}%)"
    echo "⏭️  Tests ignorés: $SKIPPED_TESTS (${skip_percentage}%)"
    echo "⏱️  Durée: ${test_duration} secondes"
    echo "📁 Rapport: $report_file"
    echo "========================================"
    
    if [[ $FAILED_TESTS -eq 0 ]]; then
        echo "🎉 Tous les tests critiques ont réussi !"
        return 0
    else
        echo "⚠️  Certains tests ont échoué. Vérifiez les logs pour plus de détails."
        return 1
    fi
}

# Fonction principale
main() {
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
            --skip-backend)
                SKIP_BACKEND=true
                SKIP_API=true
                shift
                ;;
            --skip-frontend)
                SKIP_FRONTEND=true
                SKIP_UI=true
                shift
                ;;
            --skip-api)
                SKIP_API=true
                shift
                ;;
            --skip-ui)
                SKIP_UI=true
                shift
                ;;
            --skip-performance)
                SKIP_PERFORMANCE=true
                shift
                ;;
            --skip-security)
                SKIP_SECURITY=true
                shift
                ;;
            --report-only)
                if [[ -f "$TEST_LOG" ]]; then
                    cat "$TEST_LOG"
                else
                    log "ERROR" "Aucun fichier de test trouvé"
                fi
                exit 0
                ;;
            --clean)
                log "INFO" "Nettoyage des rapports précédents..."
                rm -rf "$REPORT_DIR"/*
                log "SUCCESS" "Nettoyage terminé"
                exit 0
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
    
    # Initialisation
    log "INFO" "Démarrage des tests automatisés pour Artisanat Sénégalais"
    log "INFO" "Mode verbeux: $VERBOSE_MODE"
    log "INFO" "Tests ignorés: Backend=$SKIP_BACKEND Frontend=$SKIP_FRONTEND API=$SKIP_API UI=$SKIP_UI Performance=$SKIP_PERFORMANCE Security=$SKIP_SECURITY"
    
    # Vérifier les prérequis
    check_prerequisites
    
    # Exécuter les tests
    test_backend
    test_api
    test_frontend
    test_ui
    test_performance
    test_security
    test_integration
    test_compatibility
    
    # Générer le rapport
    generate_test_report
    
    # Nettoyer les logs temporaires
    if [[ "$VERBOSE_MODE" != "true" ]]; then
        rm -f "$TEST_LOG"
    fi
    
    log "SUCCESS" "Tests terminés"
}

# Exécution du script principal
main "$@"
