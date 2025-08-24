#!/bin/bash

# Script d'audit de sécurité pour Artisanat Sénégalais
set -e

# Configuration
AUDIT_DIR="/var/log/security-audit"
REPORT_FILE="$AUDIT_DIR/security_report_$(date +%Y%m%d_%H%M%S).txt"
SCAN_RESULTS="$AUDIT_DIR/scan_results.json"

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

# Fonction pour créer les répertoires nécessaires
setup_directories() {
    mkdir -p "$AUDIT_DIR"
    print_success "Répertoires d'audit créés"
}

# Fonction pour vérifier les vulnérabilités des dépendances
check_dependencies() {
    print_message "Vérification des vulnérabilités des dépendances..."
    
    local vulnerabilities_found=false
    
    # Vérifier les dépendances Python
    if [ -f "backend/requirements.txt" ]; then
        print_message "Vérification des dépendances Python..."
        
        if command -v safety &> /dev/null; then
            safety check -r backend/requirements.txt --json > "$AUDIT_DIR/python_vulnerabilities.json" 2>/dev/null || true
            
            if [ -s "$AUDIT_DIR/python_vulnerabilities.json" ]; then
                print_warning "Vulnérabilités Python détectées"
                vulnerabilities_found=true
            else
                print_success "Aucune vulnérabilité Python détectée"
            fi
        else
            print_warning "Safety n'est pas installé - impossible de vérifier les vulnérabilités Python"
        fi
    fi
    
    # Vérifier les dépendances Node.js
    if [ -f "frontend/package.json" ]; then
        print_message "Vérification des dépendances Node.js..."
        
        if command -v npm &> /dev/null; then
            cd frontend
            npm audit --json > "$AUDIT_DIR/node_vulnerabilities.json" 2>/dev/null || true
            cd ..
            
            if [ -s "$AUDIT_DIR/node_vulnerabilities.json" ]; then
                local vuln_count=$(jq '.metadata.vulnerabilities.total // 0' "$AUDIT_DIR/node_vulnerabilities.json" 2>/dev/null || echo "0")
                if [ "$vuln_count" -gt 0 ]; then
                    print_warning "Vulnérabilités Node.js détectées: $vuln_count"
                    vulnerabilities_found=true
                else
                    print_success "Aucune vulnérabilité Node.js détectée"
                fi
            fi
        fi
    fi
    
    if [ "$vulnerabilities_found" = true ]; then
        return 1
    fi
    
    return 0
}

# Fonction pour vérifier la configuration de sécurité
check_security_config() {
    print_message "Vérification de la configuration de sécurité..."
    
    local security_issues=()
    
    # Vérifier Django
    if [ -f "backend/artisanat_api/settings.py" ]; then
        print_message "Vérification de la configuration Django..."
        
        # Vérifier DEBUG
        if grep -q "DEBUG = True" backend/artisanat_api/settings.py; then
            security_issues+=("DEBUG est activé en production")
        fi
        
        # Vérifier SECRET_KEY
        if grep -q "SECRET_KEY = 'django-insecure" backend/artisanat_api/settings.py; then
            security_issues+=("SECRET_KEY par défaut utilisée")
        fi
        
        # Vérifier ALLOWED_HOSTS
        if grep -q "ALLOWED_HOSTS = \['\*'\]" backend/artisanat_api/settings.py; then
            security_issues+=("ALLOWED_HOSTS trop permissif")
        fi
    fi
    
    # Vérifier Nginx
    if [ -f "nginx/nginx.conf" ]; then
        print_message "Vérification de la configuration Nginx..."
        
        # Vérifier server_tokens
        if ! grep -q "server_tokens off" nginx/nginx.conf; then
            security_issues+=("server_tokens activé dans Nginx")
        fi
        
        # Vérifier les en-têtes de sécurité
        if ! grep -q "X-Frame-Options" nginx/nginx.conf; then
            security_issues+=("En-têtes de sécurité manquants dans Nginx")
        fi
    fi
    
    # Vérifier Docker
    if [ -f "docker-compose.yml" ]; then
        print_message "Vérification de la configuration Docker..."
        
        # Vérifier les variables d'environnement sensibles
        if grep -q "password" docker-compose.yml; then
            security_issues+=("Mots de passe en clair dans docker-compose.yml")
        fi
    fi
    
    # Afficher les problèmes de sécurité
    if [ ${#security_issues[@]} -gt 0 ]; then
        print_warning "Problèmes de sécurité détectés:"
        for issue in "${security_issues[@]}"; do
            echo "  ⚠️  $issue"
        done
        return 1
    else
        print_success "Aucun problème de sécurité détecté dans la configuration"
        return 0
    fi
}

# Fonction pour vérifier les permissions des fichiers
check_file_permissions() {
    print_message "Vérification des permissions des fichiers..."
    
    local permission_issues=()
    
    # Vérifier les permissions des fichiers sensibles
    local sensitive_files=(
        "backend/artisanat_api/settings.py"
        "backend/artisanat_api/local_settings.py"
        "frontend/.env"
        ".env"
        "docker-compose.yml"
    )
    
    for file in "${sensitive_files[@]}"; do
        if [ -f "$file" ]; then
            local permissions=$(stat -c%a "$file" 2>/dev/null || echo "000")
            if [ "$permissions" != "600" ] && [ "$permissions" != "640" ]; then
                permission_issues+=("$file: permissions $permissions (trop permissives)")
            fi
        fi
    done
    
    # Vérifier les permissions des répertoires
    local sensitive_dirs=(
        "backend"
        "frontend"
        "nginx"
        "traefik"
    )
    
    for dir in "${sensitive_dirs[@]}"; do
        if [ -d "$dir" ]; then
            local permissions=$(stat -c%a "$dir" 2>/dev/null || echo "000")
            if [ "$permissions" != "700" ] && [ "$permissions" != "750" ]; then
                permission_issues+=("$dir: permissions $permissions (trop permissives)")
            fi
        fi
    done
    
    # Afficher les problèmes de permissions
    if [ ${#permission_issues[@]} -gt 0 ]; then
        print_warning "Problèmes de permissions détectés:"
        for issue in "${permission_issues[@]}"; do
            echo "  ⚠️  $issue"
        done
        return 1
    else
        print_success "Permissions des fichiers correctes"
        return 0
    fi
}

# Fonction pour vérifier les ports ouverts
check_open_ports() {
    print_message "Vérification des ports ouverts..."
    
    local open_ports=()
    
    # Vérifier les ports courants
    local common_ports=(22 80 443 8000 8001 5432 6379 9200 5601)
    
    for port in "${common_ports[@]}"; do
        if netstat -tuln 2>/dev/null | grep -q ":$port "; then
            open_ports+=("Port $port ouvert")
        fi
    done
    
    # Vérifier avec ss si netstat n'est pas disponible
    if command -v ss &> /dev/null && [ ${#open_ports[@]} -eq 0 ]; then
        for port in "${common_ports[@]}"; do
            if ss -tuln 2>/dev/null | grep -q ":$port "; then
                open_ports+=("Port $port ouvert")
            fi
        done
    fi
    
    # Afficher les ports ouverts
    if [ ${#open_ports[@]} -gt 0 ]; then
        print_warning "Ports ouverts détectés:"
        for port in "${open_ports[@]}"; do
            echo "  ⚠️  $port"
        done
        return 1
    else
        print_success "Aucun port inattendu ouvert"
        return 0
    fi
}

# Fonction pour vérifier les processus en cours
check_running_processes() {
    print_message "Vérification des processus en cours..."
    
    local suspicious_processes=()
    
    # Vérifier les processus Python suspects
    local python_processes=$(pgrep -f python 2>/dev/null || echo "")
    if [ -n "$python_processes" ]; then
        for pid in $python_processes; do
            local cmdline=$(cat "/proc/$pid/cmdline" 2>/dev/null | tr '\0' ' ')
            if echo "$cmdline" | grep -q "manage.py runserver.*0.0.0.0"; then
                suspicious_processes+=("Django accessible depuis l'extérieur (PID: $pid)")
            fi
        done
    fi
    
    # Vérifier les processus Node.js suspects
    local node_processes=$(pgrep -f node 2>/dev/null || echo "")
    if [ -n "$node_processes" ]; then
        for pid in $node_processes; do
            local cmdline=$(cat "/proc/$pid/cmdline" 2>/dev/null | tr '\0' ' ')
            if echo "$cmdline" | grep -q "0.0.0.0"; then
                suspicious_processes+=("Node.js accessible depuis l'extérieur (PID: $pid)")
            fi
        done
    fi
    
    # Afficher les processus suspects
    if [ ${#suspicious_processes[@]} -gt 0 ]; then
        print_warning "Processus suspects détectés:"
        for process in "${suspicious_processes[@]}"; do
            echo "  ⚠️  $process"
        done
        return 1
    else
        print_success "Aucun processus suspect détecté"
        return 0
    fi
}

# Fonction pour vérifier les logs de sécurité
check_security_logs() {
    print_message "Vérification des logs de sécurité..."
    
    local security_events=()
    
    # Vérifier les tentatives de connexion SSH
    if [ -f "/var/log/auth.log" ]; then
        local ssh_failures=$(grep "Failed password" /var/log/auth.log | wc -l)
        if [ "$ssh_failures" -gt 10 ]; then
            security_events+=("Tentatives de connexion SSH échouées: $ssh_failures")
        fi
    fi
    
    # Vérifier les tentatives de connexion échouées
    if [ -f "/var/log/nginx/error.log" ]; then
        local nginx_errors=$(grep "error" /var/log/nginx/error.log | wc -l)
        if [ "$nginx_errors" -gt 100 ]; then
            security_events+=("Erreurs Nginx: $nginx_errors")
        fi
    fi
    
    # Vérifier les erreurs Django
    if [ -f "logs/backend.log" ]; then
        local django_errors=$(grep "ERROR" logs/backend.log | wc -l)
        if [ "$django_errors" -gt 50 ]; then
            security_events+=("Erreurs Django: $django_errors")
        fi
    fi
    
    # Afficher les événements de sécurité
    if [ ${#security_events[@]} -gt 0 ]; then
        print_warning "Événements de sécurité détectés:"
        for event in "${security_events[@]}"; do
            echo "  ⚠️  $event"
        done
        return 1
    else
        print_success "Aucun événement de sécurité suspect détecté"
        return 0
    fi
}

# Fonction pour générer le rapport de sécurité
generate_security_report() {
    print_message "Génération du rapport de sécurité..."
    
    cat > "$REPORT_FILE" << EOF
RAPPORT D'AUDIT DE SÉCURITÉ - ARTISANAT SÉNÉGALAIS
===================================================
Date: $(date)
Timestamp: $(date -Iseconds)

RÉSUMÉ EXÉCUTIF
================
Ce rapport présente les résultats de l'audit de sécurité effectué sur l'application
Artisanat Sénégalais. L'audit couvre les aspects suivants:
- Vulnérabilités des dépendances
- Configuration de sécurité
- Permissions des fichiers
- Ports ouverts
- Processus en cours
- Logs de sécurité

RÉSULTATS DÉTAILLÉS
====================

1. VULNÉRABILITÉS DES DÉPENDANCES
----------------------------------
$(if [ -f "$AUDIT_DIR/python_vulnerabilities.json" ] && [ -s "$AUDIT_DIR/python_vulnerabilities.json" ]; then
    echo "Vulnérabilités Python détectées:"
    jq -r '.vulnerabilities[] | "- \(.package_name): \(.vulnerability_id) - \(.advisory)"' "$AUDIT_DIR/python_vulnerabilities.json" 2>/dev/null || echo "Erreur lors de l'analyse des vulnérabilités Python"
else
    echo "Aucune vulnérabilité Python détectée"
fi)

$(if [ -f "$AUDIT_DIR/node_vulnerabilities.json" ] && [ -s "$AUDIT_DIR/node_vulnerabilities.json" ]; then
    echo "Vulnérabilités Node.js détectées:"
    jq -r '.advisories | to_entries[] | "- \(.value.module_name): \(.value.title)"' "$AUDIT_DIR/node_vulnerabilities.json" 2>/dev/null || echo "Erreur lors de l'analyse des vulnérabilités Node.js"
else
    echo "Aucune vulnérabilité Node.js détectée"
fi)

2. CONFIGURATION DE SÉCURITÉ
-----------------------------
$(if [ -f "$AUDIT_DIR/security_config_issues.txt" ]; then
    cat "$AUDIT_DIR/security_config_issues.txt"
else
    echo "Aucun problème de configuration détecté"
fi)

3. PERMISSIONS DES FICHIERS
---------------------------
$(if [ -f "$AUDIT_DIR/permission_issues.txt" ]; then
    cat "$AUDIT_DIR/permission_issues.txt"
else
    echo "Aucun problème de permissions détecté"
fi)

4. PORTS OUVERTS
-----------------
$(if [ -f "$AUDIT_DIR/open_ports.txt" ]; then
    cat "$AUDIT_DIR/open_ports.txt"
else
    echo "Aucun port inattendu ouvert"
fi)

5. PROCESSUS EN COURS
---------------------
$(if [ -f "$AUDIT_DIR/suspicious_processes.txt" ]; then
    cat "$AUDIT_DIR/suspicious_processes.txt"
else
    echo "Aucun processus suspect détecté"
fi)

6. LOGS DE SÉCURITÉ
--------------------
$(if [ -f "$AUDIT_DIR/security_events.txt" ]; then
    cat "$AUDIT_DIR/security_events.txt"
else
    echo "Aucun événement de sécurité suspect détecté"
fi)

RECOMMANDATIONS
===============
$(if [ -f "$AUDIT_DIR/security_config_issues.txt" ] || [ -f "$AUDIT_DIR/permission_issues.txt" ]; then
    echo "1. Corriger les problèmes de configuration de sécurité identifiés"
    echo "2. Ajuster les permissions des fichiers sensibles"
    echo "3. Mettre à jour les dépendances vulnérables"
    echo "4. Configurer les en-têtes de sécurité appropriés"
    echo "5. Implémenter la journalisation de sécurité"
else
    echo "1. Maintenir les bonnes pratiques de sécurité actuelles"
    echo "2. Effectuer des audits de sécurité réguliers"
    echo "3. Surveiller les nouvelles vulnérabilités"
    echo "4. Former l'équipe aux bonnes pratiques de sécurité"
fi)

CONCLUSION
==========
$(if [ -f "$AUDIT_DIR/security_config_issues.txt" ] || [ -f "$AUDIT_DIR/permission_issues.txt" ]; then
    echo "Des problèmes de sécurité ont été identifiés et doivent être corrigés"
    echo "avant la mise en production."
else
    echo "L'application présente un bon niveau de sécurité. Aucun problème"
    echo "critique n'a été détecté."
fi)

---
Rapport généré automatiquement par le script d'audit de sécurité
EOF
    
    print_success "Rapport de sécurité généré: $REPORT_FILE"
}

# Fonction pour effectuer l'audit complet
perform_full_audit() {
    print_message "Début de l'audit de sécurité complet..."
    
    setup_directories
    
    local overall_score=0
    local max_score=6
    
    # Vérifier les dépendances
    if check_dependencies; then
        overall_score=$((overall_score + 1))
    fi
    
    # Vérifier la configuration
    if check_security_config; then
        overall_score=$((overall_score + 1))
    fi
    
    # Vérifier les permissions
    if check_file_permissions; then
        overall_score=$((overall_score + 1))
    fi
    
    # Vérifier les ports
    if check_open_ports; then
        overall_score=$((overall_score + 1))
    fi
    
    # Vérifier les processus
    if check_running_processes; then
        overall_score=$((overall_score + 1))
    fi
    
    # Vérifier les logs
    if check_security_logs; then
        overall_score=$((overall_score + 1))
    fi
    
    # Calculer le score de sécurité
    local security_percentage=$((overall_score * 100 / max_score))
    
    print_message "Audit de sécurité terminé"
    print_message "Score de sécurité: $overall_score/$max_score ($security_percentage%)"
    
    if [ $security_percentage -ge 80 ]; then
        print_success "Niveau de sécurité: EXCELLENT"
    elif [ $security_percentage -ge 60 ]; then
        print_warning "Niveau de sécurité: BON"
    elif [ $security_percentage -ge 40 ]; then
        print_warning "Niveau de sécurité: MOYEN"
    else
        print_error "Niveau de sécurité: FAIBLE"
    fi
    
    # Générer le rapport
    generate_security_report
    
    return $overall_score
}

# Fonction pour afficher l'aide
show_help() {
    echo "Script d'audit de sécurité pour Artisanat Sénégalais"
    echo ""
    echo "Usage: $0 [COMMANDE]"
    echo ""
    echo "Commandes:"
    echo "  audit      Effectuer un audit de sécurité complet (défaut)"
    echo "  deps       Vérifier les vulnérabilités des dépendances"
    echo "  config     Vérifier la configuration de sécurité"
    echo "  perms      Vérifier les permissions des fichiers"
    echo "  ports      Vérifier les ports ouverts"
    echo "  processes  Vérifier les processus en cours"
    echo "  logs       Vérifier les logs de sécurité"
    echo "  report     Générer un rapport de sécurité"
    echo "  help       Afficher cette aide"
    echo ""
    echo "Exemples:"
    echo "  $0         # Audit complet"
    echo "  $0 deps    # Vérifier les dépendances"
    echo "  $0 config  # Vérifier la configuration"
}

# Fonction principale
main() {
    local command=${1:-audit}
    
    case $command in
        "audit")
            perform_full_audit
            ;;
        "deps")
            check_dependencies
            ;;
        "config")
            check_security_config
            ;;
        "perms")
            check_file_permissions
            ;;
        "ports")
            check_open_ports
            ;;
        "processes")
            check_running_processes
            ;;
        "logs")
            check_security_logs
            ;;
        "report")
            generate_security_report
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

