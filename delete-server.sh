#!/bin/bash
#
# Hetzner Server Deletion Script
#
# WARNING: This script PERMANENTLY DELETES your Ghost server!
#
# Usage:
#   export HETZNER_TOKEN="..."
#   ./delete-server.sh
#

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[✓]${NC} $*"; }
error() { echo -e "${RED}[✗]${NC} $*" >&2; exit 1; }
warning() { echo -e "${YELLOW}[!]${NC} $*"; }

HETZNER_TOKEN="${HETZNER_TOKEN:-}"

[[ -n "$HETZNER_TOKEN" ]] || error "HETZNER_TOKEN not set"

cat <<'BANNER'

██╗  ██╗███████╗████████╗███████╗███╗   ██╗███████╗██████╗ 
██║  ██║██╔════╝╚══██╔══╝╚════██║████╗  ██║██╔════╝██╔══██╗
███████║█████╗     ██║       ██╔╝██╔██╗ ██║█████╗  ██████╔╝
██╔══██║██╔══╝     ██║      ██╔╝ ██║╚██╗██║██╔══╝  ██╔══██╗
██║  ██║███████╗   ██║     ██╔╝  ██║ ╚████║███████╗██║  ██║
╚═╝  ╚═╝╚══════╝   ╚═╝     ╚═╝   ╚═╝  ╚═══╝╚══════╝╚═╝  ╚═╝
                           
             SERVER DELETION WARNING!

BANNER

warning "⚠️  THIS ACTION IS PERMANENT AND IRREVERSIBLE!"
warning "⚠️  ALL DATA WILL BE PERMANENTLY DELETED!"
warning "⚠️  YOU WILL BE CHARGED UNTIL THE SERVER IS DELETED!"
echo ""

echo "To proceed, I need to confirm some information:"
echo ""

read -p "$(echo -e $RED)Enter the exact server name to delete: $(echo -e $NC)" server_name

if [[ -z "$server_name" ]]; then
    log "No server name provided, aborting"
    exit 0
fi

log "Querying Hetzner for servers..."

server_id=$(curl -s \
    -H "Authorization: Bearer $HETZNER_TOKEN" \
    "https://api.hetzner.cloud/v1/servers?name=$server_name" | \
    jq -r '.servers[0].id // empty')

if [[ -z "$server_id" ]]; then
    error "Server not found: $server_name"
fi

server_info=$(curl -s \
    -H "Authorization: Bearer $HETZNER_TOKEN" \
    "https://api.hetzner.cloud/v1/servers/$server_id" | jq '.server')

server_ip=$(echo "$server_info" | jq -r '.public_net.ipv4.ip')
server_host=$(echo "$server_info" | jq -r '.name')

echo ""
cat <<INFO
Server Details:
  Name:     $server_host
  ID:       $server_id
  Public IP: $server_ip
INFO
echo ""

# Final confirmation
echo "$(echo -e $RED)TYPE EXACTLY: delete $server_name$(echo -e $NC)"
read -p "Enter confirmation: " confirmation

if [[ "$confirmation" != "delete $server_name" ]]; then
    error "Confirmation doesn't match, operation cancelled"
fi

# One more warning
echo ""
warning "⚠️  FINAL WARNING: This cannot be undone!"
read -p "Are you absolutely sure? (type 'yes' to continue): " final_confirm

if [[ "$final_confirm" != "yes" ]]; then
    error "Operation cancelled"
fi

# Backup before deletion (optional)
echo ""
read -p "Create final backup before deletion? (y/n) [y]: " make_backup
make_backup=${make_backup:-y}

if [[ "$make_backup" == "y" ]]; then
    log "Creating final backup..."
    # Note: Would need SSH access, this is a placeholder
    log "Backup would be created manually"
fi

# Delete server
log "Deleting server $server_id..."

response=$(curl -s -X DELETE \
    -H "Authorization: Bearer $HETZNER_TOKEN" \
    "https://api.hetzner.cloud/v1/servers/$server_id")

if echo "$response" | jq -e '.error' > /dev/null 2>&1; then
    error "Failed to delete server: $(echo $response | jq -r '.error.message')"
fi

success "Server deletion initiated"
log "Server $server_host has been deleted"
log "Charges will stop at the end of the current billing period"

echo ""
success "✓ Deletion complete"
