#!/bin/bash

# Script de surveillance en temps réel avec alertes
# Usage: ./monitor.sh [OPTIONS]

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
CONFIG_FILE="$PROJECT_DIR/.env"
LOG_DIR="$PROJECT_DIR/logs"
ALERT_LOG="$LOG_DIR/alerts.log"
METRICS_LOG="$LOG_DIR/metrics.log"

# Couleurs pour les logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Seuils d'alerte
CPU_THRESHOLD=80
MEMORY_THRESHOLD=85
DISK_THRESHOLD=90
RESPONSE_TIME_THRESHOLD=2000
ERROR_RATE_THRESHOLD=5
UPTIME_THRESHOLD=99.5

# Variables globales
ALERT_COUNT=0
LAST_ALERT_TIME=0
ALERT_COOLDOWN=300 # 5 minutes entre alertes
MONITORING_INTERVAL=30 # secondes
CONTINUOUS_MODE=false
QUIET_MODE=false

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
        "ALERT")
            echo -e "${PURPLE}[$timestamp] ALERT:${NC} $message"
            ;;
        "METRIC")
            if [[ "$QUIET_MODE" != "true" ]]; then
                echo -e "${CYAN}[$timestamp] METRIC:${NC} $message"
            fi
            ;;
    esac
    
    # Écrire dans le fichier de log approprié
    if [[ "$level" == "ALERT" ]]; then
        echo "[$timestamp] ALERT: $message" >> "$ALERT_LOG"
    elif [[ "$level" == "METRIC" ]]; then
        echo "[$timestamp] METRIC: $message" >> "$METRICS_LOG"
    fi
}

# Fonction pour afficher l'aide
show_help() {
    cat << EOF
Usage: $0 [OPTIONS]

Options:
    -h, --help              Afficher cette aide
    -c, --continuous        Mode continu (surveillance continue)
    -i, --interval SECONDS  Intervalle de surveillance en secondes (défaut: 30)
    -q, --quiet             Mode silencieux (pas de sortie métriques)
    -t, --thresholds        Afficher/modifier les seuils d'alerte
    -s, --status            Afficher le statut actuel des services
    -r, --report            Générer un rapport de santé
    -a, --alerts            Afficher l'historique des alertes
    --cpu THRESHOLD         Seuil CPU en pourcentage (défaut: $CPU_THRESHOLD)
    --memory THRESHOLD      Seuil mémoire en pourcentage (défaut: $MEMORY_THRESHOLD)
    --disk THRESHOLD        Seuil disque en pourcentage (défaut: $DISK_THRESHOLD)
    --response-time THRESHOLD Seuil temps de réponse en ms (défaut: $RESPONSE_TIME_THRESHOLD)
    --error-rate THRESHOLD  Seuil taux d'erreur en pourcentage (défaut: $ERROR_RATE_THRESHOLD)

Exemples:
    $0                      # Vérification unique
    $0 -c                  # Surveillance continue
    $0 -i 60              # Surveillance toutes les minutes
    $0 --cpu 90           # Définir le seuil CPU à 90%
    $0 -s                  # Statut des services
    $0 -r                  # Rapport de santé

EOF
}

# Fonction pour vérifier les prérequis
check_prerequisites() {
    log "INFO" "Vérification des prérequis..."
    
    # Créer les répertoires de logs
    mkdir -p "$LOG_DIR"
    
    # Vérifier les commandes nécessaires
    local commands=("curl" "awk" "grep" "cut" "tr")
    for cmd in "${commands[@]}"; do
        if ! command -v "$cmd" > /dev/null 2>&1; then
            log "ERROR" "Commande '$cmd' non trouvée"
            exit 1
        fi
    done
    
    log "SUCCESS" "Prérequis vérifiés"
}

# Fonction pour collecter les métriques système
collect_system_metrics() {
    local timestamp=$(date +%s)
    
    # CPU
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    cpu_usage=${cpu_usage:-0}
    
    # Mémoire
    local memory_info=$(free | grep Mem)
    local memory_total=$(echo "$memory_info" | awk '{print $2}')
    local memory_used=$(echo "$memory_info" | awk '{print $3}')
    local memory_usage=$((memory_used * 100 / memory_total))
    
    # Disque
    local disk_usage=$(df / | tail -1 | awk '{print $5}' | cut -d'%' -f1)
    
    # Charge système
    local load_average=$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | tr -d ',')
    
    # Uptime
    local uptime_seconds=$(uptime -s | date -f- +%s 2>/dev/null || echo "0")
    local current_time=$(date +%s)
    local uptime_days=$(( (current_time - uptime_seconds) / 86400 ))
    
    # Écrire les métriques
    cat >> "$METRICS_LOG" << EOF
$timestamp|SYSTEM|CPU|$cpu_usage
$timestamp|SYSTEM|MEMORY|$memory_usage
$timestamp|SYSTEM|DISK|$disk_usage
$timestamp|SYSTEM|LOAD|$load_average
$timestamp|SYSTEM|UPTIME|$uptime_days
EOF
    
    # Vérifier les seuils
    if [[ $cpu_usage -gt $CPU_THRESHOLD ]]; then
        send_alert "CPU" "CPU usage: ${cpu_usage}% (seuil: ${CPU_THRESHOLD}%)"
    fi
    
    if [[ $memory_usage -gt $MEMORY_THRESHOLD ]]; then
        send_alert "MEMORY" "Memory usage: ${memory_usage}% (seuil: ${MEMORY_THRESHOLD}%)"
    fi
    
    if [[ $disk_usage -gt $DISK_THRESHOLD ]]; then
        send_alert "DISK" "Disk usage: ${disk_usage}% (seuil: ${DISK_THRESHOLD}%)"
    fi
    
    log "METRIC" "System: CPU=${cpu_usage}% MEM=${memory_usage}% DISK=${disk_usage}% LOAD=${load_average} UPTIME=${uptime_days}d"
}

# Fonction pour collecter les métriques de l'application
collect_application_metrics() {
    local timestamp=$(date +%s)
    
    # Vérifier le backend Django
    local backend_status="unknown"
    local backend_response_time=0
    local backend_error_rate=0
    
    if curl -f -s "http://localhost:8000/api/categories/" > /dev/null 2>&1; then
        backend_status="healthy"
        backend_response_time=$(curl -w "%{time_total}" -s -o /dev/null "http://localhost:8000/api/categories/" | awk '{print $1*1000}')
    else
        backend_status="unhealthy"
        backend_error_rate=100
    fi
    
    # Vérifier le frontend
    local frontend_status="unknown"
    local frontend_response_time=0
    
    if curl -f -s "http://localhost:3000/" > /dev/null 2>&1; then
        frontend_status="healthy"
        frontend_response_time=$(curl -w "%{time_total}" -s -o /dev/null "http://localhost:3000/" | awk '{print $1*1000}')
    else
        frontend_status="unhealthy"
    fi
    
    # Vérifier la base de données
    local db_status="unknown"
    if command -v docker > /dev/null 2>&1 && docker ps | grep -q "db"; then
        if docker exec $(docker ps -q --filter "name=db") pg_isready -U postgres > /dev/null 2>&1; then
            db_status="healthy"
        else
            db_status="unhealthy"
        fi
    fi
    
    # Écrire les métriques
    cat >> "$METRICS_LOG" << EOF
$timestamp|APP|BACKEND_STATUS|$backend_status
$timestamp|APP|BACKEND_RESPONSE_TIME|$backend_response_time
$timestamp|APP|BACKEND_ERROR_RATE|$backend_error_rate
$timestamp|APP|FRONTEND_STATUS|$frontend_status
$timestamp|APP|FRONTEND_RESPONSE_TIME|$frontend_response_time
$timestamp|APP|DATABASE_STATUS|$db_status
EOF
    
    # Vérifier les seuils
    if [[ $backend_response_time -gt $RESPONSE_TIME_THRESHOLD ]]; then
        send_alert "RESPONSE_TIME" "Backend response time: ${backend_response_time}ms (seuil: ${RESPONSE_TIME_THRESHOLD}ms)"
    fi
    
    if [[ $backend_error_rate -gt $ERROR_RATE_THRESHOLD ]]; then
        send_alert "ERROR_RATE" "Backend error rate: ${backend_error_rate}% (seuil: ${ERROR_RATE_THRESHOLD}%)"
    fi
    
    if [[ $frontend_response_time -gt $RESPONSE_TIME_THRESHOLD ]]; then
        send_alert "RESPONSE_TIME" "Frontend response time: ${frontend_response_time}ms (seuil: ${RESPONSE_TIME_THRESHOLD}ms)"
    fi
    
    log "METRIC" "App: Backend=${backend_status}(${backend_response_time}ms) Frontend=${frontend_status}(${frontend_response_time}ms) DB=${db_status}"
}

# Fonction pour collecter les métriques réseau
collect_network_metrics() {
    local timestamp=$(date +%s)
    
    # Connexions actives
    local active_connections=$(netstat -an | grep ESTABLISHED | wc -l)
    
    # Ports ouverts
    local open_ports=$(netstat -tln | grep LISTEN | wc -l)
    
    # Bande passante (approximative)
    local rx_bytes=$(cat /proc/net/dev | grep eth0 | awk '{print $2}' 2>/dev/null || echo "0")
    local tx_bytes=$(cat /proc/net/dev | grep eth0 | awk '{print $10}' 2>/dev/null || echo "0")
    
    # Écrire les métriques
    cat >> "$METRICS_LOG" << EOF
$timestamp|NETWORK|ACTIVE_CONNECTIONS|$active_connections
$timestamp|NETWORK|OPEN_PORTS|$open_ports
$timestamp|NETWORK|RX_BYTES|$rx_bytes
$timestamp|NETWORK|TX_BYTES|$tx_bytes
EOF
    
    log "METRIC" "Network: Connections=${active_connections} Ports=${open_ports} RX=${rx_bytes} TX=${tx_bytes}"
}

# Fonction pour collecter les métriques Docker
collect_docker_metrics() {
    if ! command -v docker > /dev/null 2>&1; then
        return
    fi
    
    local timestamp=$(date +%s)
    
    # Conteneurs en cours d'exécution
    local running_containers=$(docker ps -q | wc -l)
    
    # Conteneurs arrêtés
    local stopped_containers=$(docker ps -a -q -f status=exited | wc -l)
    
    # Images
    local total_images=$(docker images -q | wc -l)
    
    # Utilisation des ressources Docker
    local docker_stats=$(docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}" 2>/dev/null || echo "")
    
    # Écrire les métriques
    cat >> "$METRICS_LOG" << EOF
$timestamp|DOCKER|RUNNING_CONTAINERS|$running_containers
$timestamp|DOCKER|STOPPED_CONTAINERS|$stopped_containers
$timestamp|DOCKER|TOTAL_IMAGES|$total_images
EOF
    
    if [[ -n "$docker_stats" ]]; then
        echo "$docker_stats" >> "$METRICS_LOG"
    fi
    
    log "METRIC" "Docker: Running=${running_containers} Stopped=${stopped_containers} Images=${total_images}"
}

# Fonction pour envoyer une alerte
send_alert() {
    local alert_type="$1"
    local message="$2"
    local current_time=$(date +%s)
    
    # Vérifier le cooldown
    if [[ $((current_time - LAST_ALERT_TIME)) -lt $ALERT_COOLDOWN ]]; then
        return
    fi
    
    # Envoyer l'alerte
    log "ALERT" "[$alert_type] $message"
    
    # Incrémenter le compteur d'alertes
    ((ALERT_COUNT++))
    LAST_ALERT_TIME=$current_time
    
    # Actions automatiques selon le type d'alerte
    case "$alert_type" in
        "CPU"|"MEMORY"|"DISK")
            # Redémarrer les services si nécessaire
            if [[ $ALERT_COUNT -gt 3 ]]; then
                log "WARNING" "Trop d'alertes système, redémarrage des services..."
                restart_services
            fi
            ;;
        "RESPONSE_TIME"|"ERROR_RATE")
            # Vérifier la santé des services
            check_service_health
            ;;
    esac
}

# Fonction pour vérifier la santé des services
check_service_health() {
    log "INFO" "Vérification de la santé des services..."
    
    # Vérifier le backend
    if ! curl -f -s "http://localhost:8000/api/categories/" > /dev/null 2>&1; then
        log "WARNING" "Backend non accessible, tentative de redémarrage..."
        restart_backend
    fi
    
    # Vérifier le frontend
    if ! curl -f -s "http://localhost:3000/" > /dev/null 2>&1; then
        log "WARNING" "Frontend non accessible, tentative de redémarrage..."
        restart_frontend
    fi
}

# Fonction pour redémarrer les services
restart_services() {
    log "INFO" "Redémarrage des services..."
    
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        cd "$PROJECT_DIR"
        docker-compose restart
    elif [[ -f "$PROJECT_DIR/dev-setup.sh" ]]; then
        bash "$PROJECT_DIR/dev-setup.sh" restart
    fi
    
    log "SUCCESS" "Services redémarrés"
}

# Fonction pour redémarrer le backend
restart_backend() {
    log "INFO" "Redémarrage du backend..."
    
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        cd "$PROJECT_DIR"
        docker-compose restart backend
    elif [[ -f "$PROJECT_DIR/dev-setup.sh" ]]; then
        bash "$PROJECT_DIR/dev-setup.sh" restart
    fi
}

# Fonction pour redémarrer le frontend
restart_frontend() {
    log "INFO" "Redémarrage du frontend..."
    
    if [[ -f "$PROJECT_DIR/docker-compose.yml" ]]; then
        cd "$PROJECT_DIR"
        docker-compose restart frontend
    elif [[ -f "$PROJECT_DIR/dev-setup.sh" ]]; then
        bash "$PROJECT_DIR/dev-setup.sh" restart
    fi
}

# Fonction pour afficher le statut des services
show_status() {
    log "INFO" "Statut des services:"
    echo "----------------------------------------"
    
    # Statut système
    echo "SYSTÈME:"
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    local memory_info=$(free | grep Mem)
    local memory_usage=$(( $(echo "$memory_info" | awk '{print $3}') * 100 / $(echo "$memory_info" | awk '{print $2}') ))
    local disk_usage=$(df / | tail -1 | awk '{print $5}' | cut -d'%' -f1)
    
    echo "  CPU: ${cpu_usage}%"
    echo "  Mémoire: ${memory_usage}%"
    echo "  Disque: ${disk_usage}%"
    echo ""
    
    # Statut des services
    echo "SERVICES:"
    if curl -f -s "http://localhost:8000/api/categories/" > /dev/null 2>&1; then
        echo "  Backend: ✅ En ligne"
    else
        echo "  Backend: ❌ Hors ligne"
    fi
    
    if curl -f -s "http://localhost:3000/" > /dev/null 2>&1; then
        echo "  Frontend: ✅ En ligne"
    else
        echo "  Frontend: ❌ Hors ligne"
    fi
    
    if command -v docker > /dev/null 2>&1 && docker ps | grep -q "db"; then
        echo "  Base de données: ✅ En ligne"
    else
        echo "  Base de données: ❌ Hors ligne"
    fi
    
    echo ""
    
    # Alertes récentes
    echo "ALERTES RÉCENTES:"
    if [[ -f "$ALERT_LOG" ]]; then
        tail -5 "$ALERT_LOG" | while read line; do
            echo "  $line"
        done
    else
        echo "  Aucune alerte récente"
    fi
}

# Fonction pour générer un rapport de santé
generate_health_report() {
    local report_file="$LOG_DIR/health_report_$(date +%Y%m%d_%H%M%S).txt"
    
    log "INFO" "Génération du rapport de santé: $report_file"
    
    {
        echo "RAPPORT DE SANTÉ - ARTISANAT SÉNÉGALAIS"
        echo "Généré le: $(date)"
        echo "========================================"
        echo ""
        
        echo "SYSTÈME:"
        echo "  OS: $(uname -a)"
        echo "  Uptime: $(uptime)"
        echo "  CPU: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)%"
        echo "  Mémoire: $(free -h | grep Mem | awk '{print $3 "/" $2}')"
        echo "  Disque: $(df -h / | tail -1 | awk '{print $5 " utilisé sur " $2}')"
        echo ""
        
        echo "SERVICES:"
        if curl -f -s "http://localhost:8000/api/categories/" > /dev/null 2>&1; then
            echo "  Backend: ✅ En ligne"
        else
            echo "  Backend: ❌ Hors ligne"
        fi
        
        if curl -f -s "http://localhost:3000/" > /dev/null 2>&1; then
            echo "  Frontend: ✅ En ligne"
        else
            echo "  Frontend: ❌ Hors ligne"
        fi
        
        if command -v docker > /dev/null 2>&1 && docker ps | grep -q "db"; then
            echo "  Base de données: ✅ En ligne"
        else
            echo "  Base de données: ❌ Hors ligne"
        fi
        echo ""
        
        echo "MÉTRIQUES RECENTES:"
        if [[ -f "$METRICS_LOG" ]]; then
            tail -20 "$METRICS_LOG" | while read line; do
                echo "  $line"
            done
        fi
        echo ""
        
        echo "ALERTES:"
        if [[ -f "$ALERT_LOG" ]]; then
            tail -10 "$ALERT_LOG" | while read line; do
                echo "  $line"
            done
        fi
        
    } > "$report_file"
    
    log "SUCCESS" "Rapport de santé généré: $report_file"
}

# Fonction pour afficher l'historique des alertes
show_alerts() {
    log "INFO" "Historique des alertes:"
    echo "----------------------------------------"
    
    if [[ -f "$ALERT_LOG" ]]; then
        if [[ "$1" == "all" ]]; then
            cat "$ALERT_LOG"
        else
            tail -20 "$ALERT_LOG"
        fi
    else
        echo "Aucune alerte enregistrée"
    fi
}

# Fonction pour modifier les seuils
modify_thresholds() {
    log "INFO" "Seuils actuels:"
    echo "  CPU: ${CPU_THRESHOLD}%"
    echo "  Mémoire: ${MEMORY_THRESHOLD}%"
    echo "  Disque: ${DISK_THRESHOLD}%"
    echo "  Temps de réponse: ${RESPONSE_TIME_THRESHOLD}ms"
    echo "  Taux d'erreur: ${ERROR_RATE_THRESHOLD}%"
    echo ""
    
    echo -n "Modifier les seuils ? (y/N): "
    read -r modify
    
    if [[ "$modify" =~ ^[Yy]$ ]]; then
        echo -n "Seuil CPU (${CPU_THRESHOLD}%): "
        read -r new_cpu
        if [[ -n "$new_cpu" ]]; then
            CPU_THRESHOLD=$new_cpu
        fi
        
        echo -n "Seuil mémoire (${MEMORY_THRESHOLD}%): "
        read -r new_memory
        if [[ -n "$new_memory" ]]; then
            MEMORY_THRESHOLD=$new_memory
        fi
        
        echo -n "Seuil disque (${DISK_THRESHOLD}%): "
        read -r new_disk
        if [[ -n "$new_disk" ]]; then
            DISK_THRESHOLD=$new_disk
        fi
        
        echo -n "Seuil temps de réponse (${RESPONSE_TIME_THRESHOLD}ms): "
        read -r new_response
        if [[ -n "$new_response" ]]; then
            RESPONSE_TIME_THRESHOLD=$new_response
        fi
        
        echo -n "Seuil taux d'erreur (${ERROR_RATE_THRESHOLD}%): "
        read -r new_error
        if [[ -n "$new_error" ]]; then
            ERROR_RATE_THRESHOLD=$new_error
        fi
        
        log "SUCCESS" "Seuils mis à jour"
    fi
}

# Fonction de surveillance continue
continuous_monitoring() {
    log "INFO" "Démarrage de la surveillance continue (intervalle: ${MONITORING_INTERVAL}s)"
    log "INFO" "Appuyez sur Ctrl+C pour arrêter"
    
    trap 'log "INFO" "Surveillance arrêtée"; exit 0' INT TERM
    
    while true; do
        collect_system_metrics
        collect_application_metrics
        collect_network_metrics
        collect_docker_metrics
        
        sleep "$MONITORING_INTERVAL"
    done
}

# Fonction principale
main() {
    local action="monitor"
    
    # Parser les arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -c|--continuous)
                CONTINUOUS_MODE=true
                shift
                ;;
            -i|--interval)
                MONITORING_INTERVAL="$2"
                shift 2
                ;;
            -q|--quiet)
                QUIET_MODE=true
                shift
                ;;
            -t|--thresholds)
                action="thresholds"
                shift
                ;;
            -s|--status)
                action="status"
                shift
                ;;
            -r|--report)
                action="report"
                shift
                ;;
            -a|--alerts)
                action="alerts"
                shift
                ;;
            --cpu)
                CPU_THRESHOLD="$2"
                shift 2
                ;;
            --memory)
                MEMORY_THRESHOLD="$2"
                shift 2
                ;;
            --disk)
                DISK_THRESHOLD="$2"
                shift 2
                ;;
            --response-time)
                RESPONSE_TIME_THRESHOLD="$2"
                shift 2
                ;;
            --error-rate)
                ERROR_RATE_THRESHOLD="$2"
                shift 2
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
    
    # Vérifier les prérequis
    check_prerequisites
    
    # Exécuter l'action demandée
    case "$action" in
        "monitor")
            if [[ "$CONTINUOUS_MODE" == "true" ]]; then
                continuous_monitoring
            else
                collect_system_metrics
                collect_application_metrics
                collect_network_metrics
                collect_docker_metrics
                log "SUCCESS" "Surveillance terminée"
            fi
            ;;
        "thresholds")
            modify_thresholds
            ;;
        "status")
            show_status
            ;;
        "report")
            generate_health_report
            ;;
        "alerts")
            show_alerts
            ;;
    esac
}

# Exécution du script principal
main "$@"
