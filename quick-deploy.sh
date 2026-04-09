#!/bin/bash
#
# Quick Deploy Script - Ghost on Hetzner with Tunnels
#
# This wrapper makes deployment even easier by prompting for required values
#

set -euo pipefail

# Color functions
print_header() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║         Ghost Blog - Hetzner Quick Deploy                  ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
}

print_step() {
    echo -e "\n\033[1;34m▶ $1\033[0m"
}

read_input() {
    local prompt="$1"
    local default="$2"
    local input
    
    if [[ -n "$default" ]]; then
        read -p "$(echo -e '\033[1m')$prompt [$default]: $(echo -e '\033[0m')" input
        echo "${input:-$default}"
    else
        while [[ -z "$input" ]]; do
            read -p "$(echo -e '\033[1m')$prompt: $(echo -e '\033[0m')" input
        done
        echo "$input"
    fi
}

print_header

# Step 1: Hetzner Setup
print_step "HETZNER CLOUD SETUP"
echo "Your Hetzner API token can be found at: https://console.hetzner.cloud/projects"
echo "Navigate to: Project → Security → API Tokens"
read -sp "Enter Hetzner API Token: " HETZNER_TOKEN
echo ""

# Step 2: Domain Setup
print_step "DOMAIN CONFIGURATION"
GHOST_DOMAIN=$(read_input "Enter your blog domain" "blog.example.com")
GHOST_EMAIL=$(read_input "Enter admin email (for SSL alerts)" "admin@example.com")

# Step 3: Tunnel Provider Selection
print_step "TUNNEL PROVIDER SELECTION"
echo "Choose how to access your server (SSH only via tunnel):"
echo ""
echo "  1) Tailscale (recommended) - Easy, secure, free"
echo "  2) Cloudflare Tunnel - If using Cloudflare for DNS"
echo "  3) ngrok - Quick testing, limited free tier"
echo "  4) Wireguard - Full control, self-hosted"
echo ""

read -p "Select tunnel provider (1-4) [1]: " tunnel_choice
tunnel_choice=${tunnel_choice:-1}

case "$tunnel_choice" in
    1)
        TUNNEL_PROVIDER="tailscale"
        echo ""
        echo "Get your Tailscale auth key from: https://login.tailscale.com/admin/settings/keys"
        read -sp "Enter Tailscale Auth Key: " TAILSCALE_AUTH_KEY
        echo ""
        export TAILSCALE_AUTH_KEY
        ;;
    2)
        TUNNEL_PROVIDER="cloudflare"
        echo ""
        echo "Ensure your domain is added to Cloudflare first"
        read -p "Enter Cloudflare Tunnel Token: " CLOUDFLARE_TUNNEL_TOKEN
        export CLOUDFLARE_TUNNEL_TOKEN
        ;;
    3)
        TUNNEL_PROVIDER="ngrok"
        echo ""
        echo "Get your ngrok auth token from: https://dashboard.ngrok.com/auth/your-authtoken"
        read -sp "Enter ngrok Auth Token: " NGROK_AUTH_TOKEN
        echo ""
        export NGROK_AUTH_TOKEN
        ;;
    4)
        TUNNEL_PROVIDER="wireguard"
        echo ""
        echo "Wireguard is pre-installed. Keys will be generated during deployment."
        ;;
    *)
        echo "Invalid choice, defaulting to Tailscale"
        TUNNEL_PROVIDER="tailscale"
        ;;
esac

# Step 4: SSH Key Setup
print_step "SSH KEY CONFIGURATION"
if [[ -f "$HOME/.ssh/id_rsa.pub" ]]; then
    echo "Found SSH public key: $HOME/.ssh/id_rsa.pub"
    use_existing=$(read_input "Use this key?" "yes")
    if [[ "$use_existing" == "yes" ]]; then
        SSH_KEY_PATH="$HOME/.ssh/id_rsa.pub"
    else
        SSH_KEY_PATH=$(read_input "Enter path to your SSH public key")
    fi
else
    echo "⚠️  No SSH key found at $HOME/.ssh/id_rsa.pub"
    echo "Generate one with: ssh-keygen -t ed25519"
    SSH_KEY_PATH=$(read_input "Enter path to your SSH public key")
fi

# Step 5: Server Configuration
print_step "SERVER CONFIGURATION"
HETZNER_LOCATION=$(read_input "Hetzner location (nbg1=Germany, fsn1=Germany, hel1=Finland)" "nbg1")
SERVER_TYPE=$(read_input "Server type (cx11=1GB, cx21=4GB, cx31=8GB, cx41=16GB)" "cx21")
SERVER_NAME=$(read_input "Server name" "ghost-blog-$(date +%s)")

# Step 6: Backup Configuration
print_step "BACKUP CONFIGURATION (optional)"
enable_s3_backup=$(read_input "Enable S3 backups?" "no")
if [[ "$enable_s3_backup" == "yes" ]]; then
    BACKUP_S3_BUCKET=$(read_input "S3 bucket name")
    read -sp "AWS Access Key: " BACKUP_S3_KEY
    echo ""
    read -sp "AWS Secret Key: " BACKUP_S3_SECRET
    echo ""
    export BACKUP_S3_BUCKET BACKUP_S3_KEY BACKUP_S3_SECRET
fi

# Step 7: Review Configuration
print_step "REVIEW CONFIGURATION"
cat <<REVIEW_CONFIG
╔════════════════════════════════════════════════════════════╗
║               DEPLOYMENT CONFIGURATION                    ║
╠════════════════════════════════════════════════════════════╣
║
║  Hetzner Settings:
║    Location:      $HETZNER_LOCATION
║    Server Type:   $SERVER_TYPE
║    Server Name:   $SERVER_NAME
║
║  Ghost Settings:
║    Domain:        $GHOST_DOMAIN
║    Admin Email:   $GHOST_EMAIL
║
║  SSH Access:
║    Public Key:    $SSH_KEY_PATH
║
║  Tunnel Provider: $TUNNEL_PROVIDER
║    (SSH access only via tunnel, not public internet)
║
║  Backups:
║    S3 Enabled:    $([ -n "${BACKUP_S3_BUCKET:-}" ] && echo "Yes" || echo "No")
║
╚════════════════════════════════════════════════════════════╝
REVIEW_CONFIG

confirm=$(read_input "Continue with deployment?" "yes")
if [[ "$confirm" != "yes" ]]; then
    echo "Deployment cancelled"
    exit 0
fi

# Step 8: Execute deployment
print_step "STARTING DEPLOYMENT"
echo "This may take 5-10 minutes..."
echo ""

export HETZNER_TOKEN
export TUNNEL_PROVIDER
export GHOST_DOMAIN
export GHOST_EMAIL
export SSH_KEY_PATH
export HETZNER_LOCATION
export SERVER_TYPE
export SERVER_NAME

# Find and run the main deploy script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "$SCRIPT_DIR/deploy.sh" ]]; then
    bash "$SCRIPT_DIR/deploy.sh"
else
    echo "Error: deploy.sh not found in $SCRIPT_DIR"
    echo "Make sure you're in the ghost-hetzner-deploy directory"
    exit 1
fi

print_step "DEPLOYMENT COMPLETE!"
echo ""
echo "✓ Your Ghost blog is deploying"
echo "✓ Access via: https://$GHOST_DOMAIN"
echo "✓ Admin panel: https://$GHOST_DOMAIN/ghost/"
echo "✓ SSH via tunnel: See deployment report"
echo ""
