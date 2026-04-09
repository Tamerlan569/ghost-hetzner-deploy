#!/bin/bash
#
# Post-Deployment Monitoring Script
#
# Usage:
#   ./monitor.sh connect    # Connect to server and show dashboard
#   ./monitor.sh status     # Quick status check
#   ./monitor.sh logs       # Tail logs
#   ./monitor.sh backup     # Manual backup
#

set -euo pipefail

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

REMOTE_USER="${REMOTE_USER:-root}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_rsa}"
TUNNEL_HOST="${1:-ghost-blog}"

log() { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[✓]${NC} $*"; }
error() { echo -e "${RED}[✗]${NC} $*" >&2; exit 1; }
warning() { echo -e "${YELLOW}[!]${NC} $*"; }

# SSH wrapper
run_ssh() {
    ssh -i "$SSH_KEY" -o ConnectTimeout=10 "$REMOTE_USER@$TUNNEL_HOST" "$@"
}

# Show status
show_status() {
    log "Checking Ghost status..."
    
    run_ssh <<'EOF'
        echo "=== Ghost Service ==="
        systemctl status ghost --no-pager || true
        echo ""
        echo "=== HTTP Response ==="
        curl -s -I http://localhost:2368 | head -5
        echo ""
        echo "=== Disk Usage ==="
        df -h /opt/ghost /srv/ghost
        echo ""
        echo "=== Memory Usage ==="
        free -h
        echo ""
        echo "=== Top Processes ==="
        ps aux --sort=-%cpu | head -6
EOF
}

# Connect shell
connect_shell() {
    log "Connecting to Ghost server..."
    success "Type 'exit' to disconnect"
    run_ssh -t "bash -l"
}

# Tail logs
tail_logs() {
    local service="${1:-ghost}"
    log "Tailing $service logs (Ctrl+C to stop)..."
    run_ssh journalctl -u "$service" -f
}

# Manual backup
manual_backup() {
    log "Creating manual backup..."
    run_ssh /usr/local/bin/backup-ghost.sh
    success "Backup completed"
    log "Listing backups:"
    run_ssh ls -lh /opt/ghost/backups/ | tail -10
}

# Show ghost logs
ghost_logs() {
    log "Ghost logs (last 50 lines):"
    run_ssh journalctl -u ghost -n 50
}

# Nginx logs
nginx_logs() {
    log "Nginx access log (last 20 lines):"
    run_ssh tail -20 /var/log/nginx/access.log || true
    echo ""
    log "Nginx error log (last 20 lines):"
    run_ssh tail -20 /var/log/nginx/error.log || true
}

# PostgreSQL info
db_info() {
    log "Database statistics..."
    run_ssh sudo -u postgres psql -d ghost_production <<'SQL'
        SELECT
            datname,
            pg_size_pretty(pg_database_size(datname)) AS size,
            numbackends
        FROM pg_stat_database
        WHERE datname = 'ghost_production';
SQL
}

# SSL certificate info
ssl_info() {
    log "SSL Certificate Information..."
    run_ssh <<'EOF'
        domain=$(grep -o '"url": "[^"]*"' /etc/ghost/config.production.json | cut -d'"' -f4 | sed 's|https://||')
        echo "Domain: $domain"
        echo ""
        certbot certificates --no-eff-email 2>/dev/null | grep -A 10 "$domain" || echo "Certificate not found"
EOF
}

# Health check
health_check() {
    local domain=$(run_ssh "grep -o '\"url\": \"[^\"]*\"' /etc/ghost/config.production.json | cut -d'\"' -f4")
    
    log "Health check for $domain"
    
    # Check HTTP connectivity
    if curl -s -f "$domain" > /dev/null; then
        success "HTTP connectivity: OK"
    else
        error "HTTP connectivity: FAILED"
    fi
    
    # Check Ghost admin panel
    if curl -s -f "$domain/ghost/" > /dev/null 2>&1 | head -1 | grep -q "html"; then
        success "Ghost admin panel: OK"
    else
        warning "Ghost admin panel: Check manually"
    fi
    
    # Check SSL
    if echo | openssl s_client -servername "${domain#*://}" -connect "${domain#*://}:443" 2>/dev/null | grep -q "Verify return code: 0"; then
        success "SSL certificate: Valid"
    else
        warning "SSL certificate: Issue detected"
    fi
}

# Dashboard
show_dashboard() {
    clear
    
    cat <<'BANNER'
   _____ _   _  ___   ____ _____ 
  / ___|| | | |/ _ \ / ___|_   _|
  \___ \| |_| | | | |\___ \ | |  
   ___) |  _  | |_| | ___) || |  
  |____/|_| |_|\___/  |____/ |_|  

       Ghost Blog Monitoring Dashboard
BANNER
    
    echo ""
    log "Connected to: $TUNNEL_HOST"
    echo ""
    
    show_status
    
    echo ""
    echo "Other commands:"
    echo "  ./monitor.sh ghost-logs     - Show Ghost service logs"
    echo "  ./monitor.sh nginx-logs     - Show Nginx logs"
    echo "  ./monitor.sh db-info        - Database statistics"
    echo "  ./monitor.sh ssl-info       - SSL certificate status"
    echo "  ./monitor.sh health         - Health check"
    echo "  ./monitor.sh backup         - Manual backup"
    echo "  ./monitor.sh connect        - Interactive shell"
    echo ""
}

# Main
main() {
    local command="${1:-status}"
    
    case "$command" in
        connect|shell|ssh)
            connect_shell
            ;;
        status|check)
            show_status
            ;;
        logs)
            tail_logs "${2:-ghost}"
            ;;
        ghost-logs)
            ghost_logs
            ;;
        nginx-logs)
            nginx_logs
            ;;
        backup)
            manual_backup
            ;;
        db-info|database)
            db_info
            ;;
        ssl-info|cert)
            ssl_info
            ;;
        health|healthcheck)
            health_check
            ;;
        dashboard)
            show_dashboard
            ;;
        *)
            show_dashboard
            ;;
    esac
}

# Verify SSH connection first
if ! run_ssh "echo OK" >/dev/null 2>&1; then
    error "Cannot connect to $TUNNEL_HOST via SSH"
fi

main "$@"
