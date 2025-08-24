#!/bin/bash

# Script de monitoring des performances pour Artisanat Sénégalais
set -e

# Configuration
LOG_DIR="/var/log/performance"
METRICS_FILE="$LOG_DIR/metrics.json"
ALERT_THRESHOLD_CPU=80
ALERT_THRESHOLD_MEMORY=85
ALERT_THRESHOLD_DISK=90
ALERT_THRESHOLD_RESPONSE_TIME=2000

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
    mkdir -p "$LOG_DIR"
    print_success "Répertoires de monitoring créés"
}

# Fonction pour collecter les métriques système
collect_system_metrics() {
    print_message "Collecte des métriques système..."
    
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    local memory_info=$(free -m | awk 'NR==2{printf "%.2f", $3*100/$2}')
    local disk_usage=$(df / | awk 'NR==2{print $5}' | cut -d'%' -f1)
    local load_average=$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | cut -d',' -f1)
    
    # Collecter les métriques réseau
    local network_rx=$(cat /proc/net/dev | grep eth0 | awk '{print $2}')
    local network_tx=$(cat /proc/net/dev | grep eth0 | awk '{print $10}')
    
    # Collecter les métriques des processus
    local django_processes=$(pgrep -c python || echo "0")
    local node_processes=$(pgrep -c node || echo "0")
    
    # Créer l'objet de métriques
    local metrics=$(cat << EOF
{
    "timestamp": "$(date -Iseconds)",
    "system": {
        "cpu_usage": $cpu_usage,
        "memory_usage": $memory_info,
        "disk_usage": $disk_usage,
        "load_average": $load_average
    },
    "network": {
        "bytes_received": $network_rx,
        "bytes_transmitted": $network_tx
    },
    "processes": {
        "django": $django_processes,
        "node": $node_processes
    }
}
EOF
)
    
    echo "$metrics" > "$METRICS_FILE"
    print_success "Métriques système collectées"
}

# Fonction pour collecter les métriques d'application
collect_application_metrics() {
    print_message "Collecte des métriques d'application..."
    
    local response_time_backend=0
    local response_time_frontend=0
    local http_status_backend=0
    local http_status_frontend=0
    
    # Tester le backend
    if command -v curl &> /dev/null; then
        local start_time=$(date +%s%N)
        local backend_response=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8001/api/ 2>/dev/null || echo "000")
        local end_time=$(date +%s%N)
        response_time_backend=$(((end_time - start_time) / 1000000))
        http_status_backend=$backend_response
        
        # Tester le frontend
        start_time=$(date +%s%N)
        local frontend_response=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/ 2>/dev/null || echo "000")
        end_time=$(date +%s%N)
        response_time_frontend=$(((end_time - start_time) / 1000000)
        http_status_frontend=$frontend_response
    fi
    
    # Collecter les métriques de base de données
    local db_connections=0
    local db_size=0
    
    if [ -f "backend/db.sqlite3" ]; then
        db_size=$(stat -c%s backend/db.sqlite3 2>/dev/null || echo "0")
    fi
    
    # Mettre à jour le fichier de métriques
    local current_metrics=$(cat "$METRICS_FILE" 2>/dev/null || echo "{}")
    local updated_metrics=$(echo "$current_metrics" | jq --arg timestamp "$(date -Iseconds)" \
        --argjson backend_response_time $response_time_backend \
        --argjson frontend_response_time $response_time_frontend \
        --argjson backend_status $http_status_backend \
        --argjson frontend_status $http_status_frontend \
        --argjson db_connections $db_connections \
        --argjson db_size $db_size \
        '. + {
            "application": {
                "backend": {
                    "response_time": $backend_response_time,
                    "http_status": $backend_status
                },
                "frontend": {
                    "response_time": $frontend_response_time,
                    "http_status": $frontend_status
                },
                "database": {
                    "connections": $db_connections,
                    "size_bytes": $db_size
                }
            }
        }' 2>/dev/null || echo "$current_metrics")
    
    echo "$updated_metrics" > "$METRICS_FILE"
    print_success "Métriques d'application collectées"
}

# Fonction pour analyser les métriques
analyze_metrics() {
    print_message "Analyse des métriques..."
    
    if [ ! -f "$METRICS_FILE" ]; then
        print_warning "Fichier de métriques non trouvé"
        return
    fi
    
    local metrics=$(cat "$METRICS_FILE")
    local alerts=()
    
    # Analyser l'utilisation CPU
    local cpu_usage=$(echo "$metrics" | jq -r '.system.cpu_usage // 0' 2>/dev/null || echo "0")
    if (( $(echo "$cpu_usage > $ALERT_THRESHOLD_CPU" | bc -l) )); then
        alerts+=("CPU usage élevé: ${cpu_usage}%")
    fi
    
    # Analyser l'utilisation mémoire
    local memory_usage=$(echo "$metrics" | jq -r '.system.memory_usage // 0' 2>/dev/null || echo "0")
    if (( $(echo "$memory_usage > $ALERT_THRESHOLD_MEMORY" | bc -l) )); then
        alerts+=("Mémoire usage élevé: ${memory_usage}%")
    fi
    
    # Analyser l'utilisation disque
    local disk_usage=$(echo "$metrics" | jq -r '.system.disk_usage // 0' 2>/dev/null || echo "0")
    if (( $(echo "$disk_usage > $ALERT_THRESHOLD_DISK" | bc -l) )); then
        alerts+=("Disque usage élevé: ${disk_usage}%")
    fi
    
    # Analyser le temps de réponse
    local backend_response_time=$(echo "$metrics" | jq -r '.application.backend.response_time // 0' 2>/dev/null || echo "0")
    if (( backend_response_time > ALERT_THRESHOLD_RESPONSE_TIME )); then
        alerts+=("Temps de réponse backend élevé: ${backend_response_time}ms")
    fi
    
    local frontend_response_time=$(echo "$metrics" | jq -r '.application.frontend.response_time // 0' 2>/dev/null || echo "0")
    if (( frontend_response_time > ALERT_THRESHOLD_RESPONSE_TIME )); then
        alerts+=("Temps de réponse frontend élevé: ${frontend_response_time}ms")
    fi
    
    # Analyser les codes de statut HTTP
    local backend_status=$(echo "$metrics" | jq -r '.application.backend.http_status // 0' 2>/dev/null || echo "0")
    if (( backend_status >= 400 )); then
        alerts+=("Erreur HTTP backend: ${backend_status}")
    fi
    
    local frontend_status=$(echo "$metrics" | jq -r '.application.frontend.http_status // 0' 2>/dev/null || echo "0")
    if (( frontend_status >= 400 )); then
        alerts+=("Erreur HTTP frontend: ${frontend_status}")
    fi
    
    # Afficher les alertes
    if [ ${#alerts[@]} -gt 0 ]; then
        print_warning "Alertes détectées:"
        for alert in "${alerts[@]}"; do
            echo "  ⚠️  $alert"
        done
        
        # Enregistrer les alertes
        echo "$(date -Iseconds) - Alertes: ${alerts[*]}" >> "$LOG_DIR/alerts.log"
    else
        print_success "Aucune alerte détectée"
    fi
}

# Fonction pour générer un rapport
generate_report() {
    print_message "Génération du rapport de performance..."
    
    if [ ! -f "$METRICS_FILE" ]; then
        print_warning "Fichier de métriques non trouvé"
        return
    fi
    
    local metrics=$(cat "$METRICS_FILE")
    local report_file="$LOG_DIR/report_$(date +%Y%m%d_%H%M%S).txt"
    
    cat > "$report_file" << EOF
RAPPORT DE PERFORMANCE - ARTISANAT SÉNÉGALAIS
===============================================
Date: $(date)
Timestamp: $(echo "$metrics" | jq -r '.timestamp // "N/A"')

MÉTRIQUES SYSTÈME
------------------
CPU Usage: $(echo "$metrics" | jq -r '.system.cpu_usage // "N/A"')%
Memory Usage: $(echo "$metrics" | jq -r '.system.memory_usage // "N/A"')%
Disk Usage: $(echo "$metrics" | jq -r '.system.disk_usage // "N/A"')%
Load Average: $(echo "$metrics" | jq -r '.system.load_average // "N/A"')

MÉTRIQUES RÉSEAU
-----------------
Bytes Received: $(echo "$metrics" | jq -r '.network.bytes_received // "N/A"')
Bytes Transmitted: $(echo "$metrics" | jq -r '.network.bytes_transmitted // "N/A"')

MÉTRIQUES PROCESSUS
--------------------
Django Processes: $(echo "$metrics" | jq -r '.processes.django // "N/A"')
Node Processes: $(echo "$metrics" | jq -r '.processes.node // "N/A"')

MÉTRIQUES APPLICATION
---------------------
Backend:
  - Response Time: $(echo "$metrics" | jq -r '.application.backend.response_time // "N/A"')ms
  - HTTP Status: $(echo "$metrics" | jq -r '.application.backend.http_status // "N/A"')

Frontend:
  - Response Time: $(echo "$metrics" | jq -r '.application.frontend.response_time // "N/A"')ms
  - HTTP Status: $(echo "$metrics" | jq -r '.application.frontend.http_status // "N/A"')

Database:
  - Connections: $(echo "$metrics" | jq -r '.application.database.connections // "N/A"')
  - Size: $(echo "$metrics" | jq -r '.application.database.size_bytes // "N/A"') bytes

SEUILS D'ALERTE
----------------
CPU: ${ALERT_THRESHOLD_CPU}%
Memory: ${ALERT_THRESHOLD_MEMORY}%
Disk: ${ALERT_THRESHOLD_DISK}%
Response Time: ${ALERT_THRESHOLD_RESPONSE_TIME}ms

STATUT
-------
$(if [ -f "$LOG_DIR/alerts.log" ]; then
    echo "Dernières alertes:"
    tail -5 "$LOG_DIR/alerts.log" | while read line; do
        echo "  $line"
    done
else
    echo "Aucune alerte enregistrée"
fi)
EOF
    
    print_success "Rapport généré: $report_file"
}

# Fonction pour nettoyer les anciens logs
cleanup_old_logs() {
    print_message "Nettoyage des anciens logs..."
    
    # Supprimer les rapports de plus de 30 jours
    find "$LOG_DIR" -name "report_*.txt" -mtime +30 -delete 2>/dev/null || true
    
    # Supprimer les métriques de plus de 7 jours
    find "$LOG_DIR" -name "metrics_*.json" -mtime +7 -delete 2>/dev/null || true
    
    # Limiter la taille du fichier d'alertes
    if [ -f "$LOG_DIR/alerts.log" ] && [ $(stat -c%s "$LOG_DIR/alerts.log") -gt 10485760 ]; then
        tail -1000 "$LOG_DIR/alerts.log" > "$LOG_DIR/alerts.log.tmp"
        mv "$LOG_DIR/alerts.log.tmp" "$LOG_DIR/alerts.log"
    fi
    
    print_success "Nettoyage terminé"
}

# Fonction pour afficher l'aide
show_help() {
    echo "Script de monitoring des performances pour Artisanat Sénégalais"
    echo ""
    echo "Usage: $0 [COMMANDE] [OPTIONS]"
    echo ""
    echo "Commandes:"
    echo "  collect     Collecter les métriques"
    echo "  analyze     Analyser les métriques"
    echo "  report      Générer un rapport"
    echo "  cleanup     Nettoyer les anciens logs"
    echo "  monitor     Mode monitoring continu"
    echo "  help        Afficher cette aide"
    echo ""
    echo "Options:"
    echo "  -i, --interval SECONDS    Intervalle de collecte (défaut: 60)"
    echo "  -d, --duration SECONDS    Durée du monitoring (défaut: 3600)"
    echo ""
    echo "Exemples:"
    echo "  $0 collect"
    echo "  $0 analyze"
    echo "  $0 report"
    echo "  $0 monitor -i 30 -d 7200"
}

# Fonction pour le monitoring continu
continuous_monitoring() {
    local interval=60
    local duration=3600
    
    # Parser les options
    while [[ $# -gt 0 ]]; do
        case $1 in
            -i|--interval)
                interval="$2"
                shift 2
                ;;
            -d|--duration)
                duration="$2"
                shift 2
                ;;
            *)
                shift
                ;;
        esac
    done
    
    print_message "Démarrage du monitoring continu..."
    print_message "Intervalle: ${interval}s, Durée: ${duration}s"
    
    local start_time=$(date +%s)
    local end_time=$((start_time + duration))
    
    while [ $(date +%s) -lt $end_time ]; do
        print_message "Collecte des métriques..."
        
        collect_system_metrics
        collect_application_metrics
        analyze_metrics
        
        local remaining=$((end_time - $(date +%s)))
        if [ $remaining -gt 0 ]; then
            print_message "Prochaine collecte dans ${interval}s (${remaining}s restant)"
            sleep "$interval"
        fi
    done
    
    print_success "Monitoring terminé"
}

# Fonction principale
main() {
    local command=${1:-help}
    
    case $command in
        "collect")
            setup_directories
            collect_system_metrics
            collect_application_metrics
            ;;
        "analyze")
            analyze_metrics
            ;;
        "report")
            generate_report
            ;;
        "cleanup")
            cleanup_old_logs
            ;;
        "monitor")
            continuous_monitoring "${@:2}"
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

