#!/bin/bash
#
# Ghost Data Restore Script
#
# Usage:
#   ./restore.sh                              # Interactive restore
#   ./restore.sh /path/to/backup.tar.gz       # Restore from file
#

set -euo pipefail

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[✓]${NC} $*"; }
error() { echo -e "${RED}[✗]${NC} $*" >&2; exit 1; }
warning() { echo -e "${YELLOW}[!]${NC} $*"; }

BACKUP_FILE="${1:-}"
REMOTE_USER="${REMOTE_USER:-root}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_rsa}"
TUNNEL_HOST="${TUNNEL_HOST:-ghost-blog}"

# SSH wrapper
run_ssh() {
    ssh -i "$SSH_KEY" "$REMOTE_USER@$TUNNEL_HOST" "$@"
}

# List available backups
list_backups() {
    log "Available backups:"
    echo ""
    run_ssh "ls -lh /opt/ghost/backups/ | tail -20"
    echo ""
}

main() {
    # Determine backup file
    if [[ -z "$BACKUP_FILE" ]]; then
        list_backups
        
        read -p "$(echo -e $BLUE)Enter backup filename to restore:$(echo -e $NC) " BACKUP_FILE
    fi
    
    if [[ -z "$BACKUP_FILE" ]]; then
        error "No backup file specified"
    fi
    
    # Get full path
    if [[ ! "$BACKUP_FILE" =~ ^/ ]]; then
        BACKUP_FILE="/opt/ghost/backups/$BACKUP_FILE"
    fi
    
    # Verify backup exists
    log "Verifying backup exists..."
    if ! run_ssh "test -f '$BACKUP_FILE'"; then
        error "Backup file not found: $BACKUP_FILE"
    fi
    success "Backup file found"
    
    # Show warning
    echo ""
    warning "⚠️  BACKUP RESTORE WARNING ⚠️"
    cat <<EOF
This will restore Ghost from a backup. Current data will be REPLACED.

Backup file: $BACKUP_FILE

Current posts and changes since this backup will be lost.
EOF
    echo ""
    read -p "$(echo -e $YELLOW)Type 'restore' to continue: $(echo -e $NC)" confirm
    
    if [[ "$confirm" != "restore" ]]; then
        log "Restore cancelled"
        exit 0
    fi
    
    # Perform restore
    log "Starting restore process..."
    echo ""
    
    run_ssh <<REMOTE_SCRIPT
        set -e
        
        echo "Stopping Ghost service..."
        systemctl stop ghost
        
        echo "Backing up current data..."
        mkdir -p /opt/ghost/pre-restore-backup
        tar -czf /opt/ghost/pre-restore-backup/pre-restore-$(date +%Y%m%d-%H%M%S).tar.gz \
            /opt/ghost/blog /srv/ghost || true
        
        echo "Extracting backup..."
        cd /
        tar -xzf "$BACKUP_FILE"
        
        echo "Fixing permissions..."
        chown -R ghost:ghost /opt/ghost /srv/ghost
        
        echo "Starting Ghost service..."
        systemctl restart ghost
        
        echo "Waiting for Ghost to start..."
        sleep 5
        
        # Verify
        if systemctl is-active --quiet ghost; then
            echo "✓ Ghost service is running"
        else
            echo "✗ Ghost service failed to start"
            exit 1
        fi
REMOTE_SCRIPT
    
    success "Restore completed successfully!"
    log "Ghost has been restored from backup"
    log "Waiting for service to fully start..."
    sleep 10
    
    # Verify
    run_ssh systemctl status ghost --no-pager | head -10
    
    echo ""
    success "Blog is now online with restored data"
}

main "$@"
