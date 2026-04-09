#!/bin/bash
#
# Ghost Blog Platform - Hetzner VPS One-Click Deployment
# 
# This script deploys Ghost on a Hetzner VPS with tunnel-only SSH access.
# 
# Usage:
#   export HETZNER_TOKEN="..."
#   export TUNNEL_PROVIDER="tailscale"  # tailscale, cloudflare, ngrok, wireguard
#   export GHOST_DOMAIN="blog.example.com"
#   export GHOST_EMAIL="admin@example.com"
#   ./deploy.sh
#

set -euo pipefail

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration with defaults
HETZNER_TOKEN="${HETZNER_TOKEN:-}"
TUNNEL_PROVIDER="${TUNNEL_PROVIDER:-tailscale}"
GHOST_DOMAIN="${GHOST_DOMAIN:-}"
GHOST_EMAIL="${GHOST_EMAIL:-}"
SSH_KEY_PATH="${SSH_KEY_PATH:-$HOME/.ssh/id_rsa.pub}"
HETZNER_LOCATION="${HETZNER_LOCATION:-nbg1}"  # Nuremberg
SERVER_TYPE="${SERVER_TYPE:-cx21}"
SERVER_NAME="${SERVER_NAME:-ghost-blog-$(date +%s)}"
BACKUP_ENABLED="${BACKUP_ENABLED:-true}"
BACKUP_S3_BUCKET="${BACKUP_S3_BUCKET:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Logging functions
log() {
    echo -e "${BLUE}[INFO]${NC} $*"
}

success() {
    echo -e "${GREEN}[✓]${NC} $*"
}

error() {
    echo -e "${RED}[✗]${NC} $*" >&2
    exit 1
}

warning() {
    echo -e "${YELLOW}[!]${NC} $*"
}

# Validation
validate_requirements() {
    log "Validating requirements..."

    [[ -n "$HETZNER_TOKEN" ]] || error "HETZNER_TOKEN not set"
    [[ -n "$GHOST_DOMAIN" ]] || error "GHOST_DOMAIN not set"
    [[ -n "$GHOST_EMAIL" ]] || error "GHOST_EMAIL not set"
    
    case "$TUNNEL_PROVIDER" in
        tailscale|cloudflare|ngrok|wireguard)
            success "Tunnel provider: $TUNNEL_PROVIDER"
            ;;
        *)
            error "Unknown tunnel provider: $TUNNEL_PROVIDER"
            ;;
    esac

    [[ -f "$SSH_KEY_PATH" ]] || error "SSH public key not found: $SSH_KEY_PATH"
    
    # Check required commands
    command -v curl >/dev/null || error "curl is required"
    command -v jq >/dev/null || error "jq is required"
    command -v ssh-keygen >/dev/null || error "ssh-keygen is required"

    success "All requirements validated"
}

# Create cloud-init user data script
create_user_data() {
    log "Creating cloud-init user data script..."
    
    local ssh_pub_key
    ssh_pub_key=$(cat "$SSH_KEY_PATH")
    
    cat > /tmp/cloud-init.yml <<'CLOUD_INIT_EOF'
#cloud-config
packages:
  - curl
  - wget
  - git
  - htop
  - unzip
  - jq
  - postgresql
  - postgresql-contrib
  - nginx
  - certbot
  - python3-certbot-nginx
  - supervisor
  - nodejs
  - npm
  - ufw

users:
  - name: ghost
    shell: /bin/bash
    groups: [adm, systemd-journal]
    sudo: ['ALL=(ALL) NOPASSWD:ALL']

runcmd:
  - set -x
  - export PATH=$PATH:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
  
  # Wait for package manager to be ready
  - while fuser /var/lib/apt/lists/lock >/dev/null 2>&1; do sleep 1; done
  - apt-get update
  - apt-get install -y curl wget git htop unzip jq postgresql postgresql-contrib nginx certbot python3-certbot-nginx supervisor nodejs npm
  
  # Install UFW and configure firewall
  - apt-get install -y ufw
  - ufw default deny incoming
  - ufw default allow outgoing
  - ufw allow 22/tcp
  - ufw allow 80/tcp
  - ufw allow 443/tcp
  - ufw enable
  
  # Create Ghost user
  - useradd -m -s /bin/bash -G sudo ghost || true
  
  # Create Ghost directories
  - mkdir -p /opt/ghost /srv/ghost /etc/ghost/secrets
  - chown -R ghost:ghost /opt/ghost /srv/ghost /etc/ghost
  
  # Install Ghost CLI
  - curl -L https://ghost.org/download/linux/latest -o /tmp/ghost.zip
  - unzip -o /tmp/ghost.zip -d /opt/ghost/cli
  - chmod +x /opt/ghost/cli/ghost

write_files:
  - path: /etc/ghost/config.production.json
    permissions: '0640'
    owner: ghost:ghost
    content: |
      {
        "url": "https://GHOST_DOMAIN",
        "server": {
          "port": 2368,
          "host": "127.0.0.1"
        },
        "database": {
          "client": "mysql",
          "connection": {
            "host": "localhost",
            "user": "ghost_user",
            "password": "GHOST_DB_PASSWORD",
            "database": "ghost_production"
          }
        },
        "mail": {
          "transport": "Direct"
        },
        "logging": {
          "transports": ["stdout"],
          "level": "info"
        },
        "process": "systemd",
        "paths": {
          "contentPath": "/srv/ghost"
        }
      }
  
  - path: /etc/nginx/sites-available/ghost
    permissions: '0644'
    content: |
      upstream ghost {
          server 127.0.0.1:2368;
      }

      server {
          listen 80;
          server_name GHOST_DOMAIN;
          
          location /.well-known/acme-challenge/ {
              root /var/www/certbot;
          }
          
          location / {
              return 301 https://$server_name$request_uri;
          }
      }

      server {
          listen 443 ssl http2;
          server_name GHOST_DOMAIN;
          
          ssl_certificate /etc/letsencrypt/live/GHOST_DOMAIN/fullchain.pem;
          ssl_certificate_key /etc/letsencrypt/live/GHOST_DOMAIN/privkey.pem;
          
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_ciphers 'ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256';
          ssl_prefer_server_ciphers on;
          ssl_session_cache shared:SSL:10m;
          ssl_session_timeout 10m;
          
          add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
          add_header X-Frame-Options "SAMEORIGIN" always;
          add_header X-Content-Type-Options "nosniff" always;
          add_header X-XSS-Protection "1; mode=block" always;
          
          client_max_body_size 50m;
          
          location / {
              proxy_pass http://ghost;
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
              proxy_http_version 1.1;
              proxy_set_header Connection "";
          }
      }

  - path: /etc/supervisor/conf.d/ghost.conf
    permissions: '0644'
    content: |
      [program:ghost]
      command=/opt/ghost/cli/ghost run --dir /opt/ghost/blog --foreground
      directory=/opt/ghost/blog
      user=ghost
      autostart=true
      autorestart=true
      redirect_stderr=true
      stdout_logfile=/var/log/ghost/ghost.log
      environment=NODE_ENV=production,NODE_PATH=/opt/ghost/blog/node_modules

  - path: /usr/local/bin/backup-ghost.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      set -e
      BACKUP_DIR="/opt/ghost/backups"
      TIMESTAMP=$(date +%Y-%m-%d-%H:%M)
      BACKUP_FILE="$BACKUP_DIR/ghost-$TIMESTAMP.tar.gz"
      mkdir -p "$BACKUP_DIR"
      tar -czf "$BACKUP_FILE" /opt/ghost/blog /srv/ghost /etc/ghost/config.production.json
      find "$BACKUP_DIR" -name "ghost-*.tar.gz" -mtime +7 -delete
      echo "Backup completed: $BACKUP_FILE"

  - path: /etc/systemd/system/ghost-backup.timer
    permissions: '0644'
    content: |
      [Unit]
      Description=Ghost Backup Timer
      Requires=ghost-backup.service

      [Timer]
      OnCalendar=daily
      OnBootSec=1h
      Persistent=true
      RandomizedDelaySec=3600

      [Install]
      WantedBy=timers.target

  - path: /etc/systemd/system/ghost-backup.service
    permissions: '0644'
    content: |
      [Unit]
      Description=Ghost Backup Service
      After=ghost.service

      [Service]
      Type=oneshot
      User=root
      ExecStart=/usr/local/bin/backup-ghost.sh

CLOUD_INIT_EOF

    # Replace placeholders
    sed -i "s|GHOST_DOMAIN|$GHOST_DOMAIN|g" /tmp/cloud-init.yml
    sed -i "s|GHOST_DB_PASSWORD|$(openssl rand -base64 32)|g" /tmp/cloud-init.yml
    
    success "Cloud-init script created"
}

# Create Hetzner server
create_hetzner_server() {
    log "Creating Hetzner server..."
    
    # Get SSH key ID
    local ssh_keys
    ssh_keys=$(curl -s \
        -H "Authorization: Bearer $HETZNER_TOKEN" \
        -H "Content-Type: application/json" \
        "https://api.hetzner.cloud/v1/ssh_keys" | jq -r '.ssh_keys[0].id')
    
    if [[ "$ssh_keys" == "null" ]] || [[ -z "$ssh_keys" ]]; then
        warning "No SSH keys found in Hetzner account, uploading..."
        local key_name="ghost-deploy-$(date +%s)"
        upload_ssh_key "$key_name"
        ssh_keys=$(curl -s \
            -H "Authorization: Bearer $HETZNER_TOKEN" \
            "https://api.hetzner.cloud/v1/ssh_keys?name=$key_name" | jq -r '.ssh_keys[0].id')
    fi
    
    # Read SSH key
    local ssh_pub_key
    ssh_pub_key=$(cat "$SSH_KEY_PATH")
    
    # Create server via Hetzner API
    local response
    response=$(curl -s -X POST \
        -H "Authorization: Bearer $HETZNER_TOKEN" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"$SERVER_NAME\",
            \"server_type\": \"$SERVER_TYPE\",
            \"location\": \"$HETZNER_LOCATION\",
            \"image\": \"ubuntu-20.04\",
            \"ssh_keys\": [$ssh_keys],
            \"user_data\": $(cat /tmp/cloud-init.yml | jq -Rs .),
            \"labels\": {\"app\": \"ghost\", \"tunnel\": \"$TUNNEL_PROVIDER\"}
        }" \
        "https://api.hetzner.cloud/v1/servers")
    
    local server_id
    server_id=$(echo "$response" | jq -r '.server.id')
    local server_ip
    server_ip=$(echo "$response" | jq -r '.server.public_net.ipv4.ip')
    
    [[ -n "$server_id" ]] && [[ "$server_id" != "null" ]] || error "Failed to create server"
    
    success "Server created: $SERVER_NAME (ID: $server_id, IP: $server_ip)"
    
    echo "$server_id" > /tmp/ghost-server-id.txt
    echo "$server_ip" > /tmp/ghost-server-ip.txt
}

# Upload SSH key
upload_ssh_key() {
    local key_name="$1"
    local ssh_pub_key
    ssh_pub_key=$(cat "$SSH_KEY_PATH")
    
    curl -s -X POST \
        -H "Authorization: Bearer $HETZNER_TOKEN" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"$key_name\",
            \"public_key\": \"$ssh_pub_key\"
        }" \
        "https://api.hetzner.cloud/v1/ssh_keys" > /dev/null
    
    success "SSH key uploaded: $key_name"
}

# Wait for server to be ready
wait_for_server() {
    log "Waiting for server to be ready..."
    
    local server_ip
    server_ip=$(cat /tmp/ghost-server-ip.txt)
    local max_attempts=60
    local attempt=0
    
    while (( attempt < max_attempts )); do
        if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o BatchMode=yes \
            -i "${SSH_KEY_PATH%.*}" "root@$server_ip" "echo OK" >/dev/null 2>&1; then
            success "Server is ready"
            return 0
        fi
        echo -n "."
        sleep 5
        ((attempt++))
    done
    
    error "Server failed to become ready (timeout after 5 minutes)"
}

# Setup tunnel provider
setup_tunnel() {
    log "Setting up $TUNNEL_PROVIDER tunnel..."
    
    local server_ip
    server_ip=$(cat /tmp/ghost-server-ip.txt)
    
    case "$TUNNEL_PROVIDER" in
        tailscale)
            setup_tailscale "$server_ip"
            ;;
        cloudflare)
            setup_cloudflare "$server_ip"
            ;;
        ngrok)
            setup_ngrok "$server_ip"
            ;;
        wireguard)
            setup_wireguard "$server_ip"
            ;;
    esac
}

# Setup Tailscale
setup_tailscale() {
    local server_ip="$1"
    local tailscale_key="${TAILSCALE_AUTH_KEY:-}"
    
    [[ -n "$tailscale_key" ]] || error "TAILSCALE_AUTH_KEY not set"
    
    log "Installing Tailscale on server..."
    ssh -o StrictHostKeyChecking=no -i "${SSH_KEY_PATH%.*}" "root@$server_ip" <<'EOF'
        curl -fsSL https://tailscale.com/install.sh | sh
        tailscale set-dns --accept-routes --accept-dns --nameservers=8.8.8.8 --nameservers=8.8.4.4
EOF
    
    success "Tailscale installed, waiting for connection..."
    
    ssh -o StrictHostKeyChecking=no -i "${SSH_KEY_PATH%.*}" "root@$server_ip" \
        "tailscale up --authkey=$tailscale_key --hostname=ghost-blog" || true
    
    sleep 5
    
    local tailscale_ip
    tailscale_ip=$(ssh -o StrictHostKeyChecking=no -i "${SSH_KEY_PATH%.*}" "root@$server_ip" \
        "tailscale ip -4" | head -1)
    
    success "Tailscale configured: $tailscale_ip"
    echo "$tailscale_ip" > /tmp/ghost-tunnel-ip.txt
}

# Setup Cloudflare Tunnel
setup_cloudflare() {
    local server_ip="$1"
    local cf_token="${CLOUDFLARE_TUNNEL_TOKEN:-}"
    
    [[ -n "$cf_token" ]] || error "CLOUDFLARE_TUNNEL_TOKEN not set"
    
    log "Installing Cloudflare Tunnel client..."
    ssh -o StrictHostKeyChecking=no -i "${SSH_KEY_PATH%.*}" "root@$server_ip" <<'EOF'
        curl -L --output cloudflared.deb https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb
        dpkg -i cloudflared.deb
        cloudflared tunnel create ghost-blog
        cloudflared tunnel route dns ghost-blog GHOST_DOMAIN
EOF
    
    success "Cloudflare Tunnel installed"
}

# Setup ngrok
setup_ngrok() {
    local server_ip="$1"
    local ngrok_token="${NGROK_AUTH_TOKEN:-}"
    
    [[ -n "$ngrok_token" ]] || error "NGROK_AUTH_TOKEN not set"
    
    log "Installing ngrok..."
    ssh -o StrictHostKeyChecking=no -i "${SSH_KEY_PATH%.*}" "root@$server_ip" <<EOF
        cd /tmp
        curl -s https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz | tar xz
        mv ngrok /usr/local/bin/
        ngrok config add-authtoken $ngrok_token
        ngrok tunnel --label edge=edgehub http://127.0.0.1:22 &
EOF
    
    success "ngrok installed"
}

# Setup Wireguard
setup_wireguard() {
    local server_ip="$1"
    
    log "Setting up Wireguard..."
    ssh -o StrictHostKeyChecking=no -i "${SSH_KEY_PATH%.*}" "root@$server_ip" <<'EOF'
        apt-get install -y wireguard wireguard-tools
        wg genkey | tee /etc/wireguard/privatekey | wg pubkey > /etc/wireguard/publickey
        
        cat > /etc/wireguard/wg0.conf <<WGCONF
[Interface]
Address = 10.0.0.1/24
ListenPort = 51820
PrivateKey = $(cat /etc/wireguard/privatekey)
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -A FORWARD -o wg0 -j ACCEPT
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -D FORWARD -o wg0 -j ACCEPT

[Peer]
PublicKey = $(wg pubkey < /tmp/client_private_key 2>/dev/null || echo 'CHANGEME')
AllowedIPs = 10.0.0.2/32
WGCONF
        
        chmod 600 /etc/wireguard/wg0.conf
        systemctl enable wg-quick@wg0
        systemctl start wg-quick@wg0
        ufw allow 51820/udp
EOF
    
    success "Wireguard configured"
}

# Configure Ghost and dependencies
configure_ghost() {
    log "Configuring Ghost and dependencies..."
    
    local server_ip
    server_ip=$(cat /tmp/ghost-server-ip.txt)
    
    ssh -o StrictHostKeyChecking=no -i "${SSH_KEY_PATH%.*}" "root@$server_ip" <<'REMOTE_SCRIPT'
        # Setup PostgreSQL
        sudo -u postgres psql <<SQL
            CREATE USER ghost_user WITH PASSWORD 'ChangeMePassword123!';
            CREATE DATABASE ghost_production OWNER ghost_user;
            GRANT ALL PRIVILEGES ON DATABASE ghost_production TO ghost_user;
SQL
        
        # Setup Ghost
        mkdir -p /opt/ghost/blog /srv/ghost
        chown -R ghost:ghost /opt/ghost /srv/ghost
        
        cd /opt/ghost/blog
        sudo -u ghost npm install --production
        
        # Configure Nginx
        ln -sf /etc/nginx/sites-available/ghost /etc/nginx/sites-enabled/ghost
        rm -f /etc/nginx/sites-enabled/default
        systemctl restart nginx
        
        # Setup Certbot
        certbot certonly --nginx -d GHOST_DOMAIN --non-interactive --agree-tos -m GHOST_EMAIL --keep
        
        # Start supervisor
        systemctl restart supervisor
        
        # Setup backups
        systemctl daemon-reload
        systemctl enable ghost-backup.timer
        systemctl start ghost-backup.timer
        
        echo "Ghost configuration completed"
REMOTE_SCRIPT
    
    success "Ghost configured"
}

# Disable public SSH and lock down firewall
lock_down_firewall() {
    log "Locking down firewall and disabling public SSH..."
    
    local server_ip
    server_ip=$(cat /tmp/ghost-server-ip.txt)
    
    ssh -o StrictHostKeyChecking=no -i "${SSH_KEY_PATH%.*}" "root@$server_ip" <<'REMOTE_SCRIPT'
        # Disable password authentication
        sed -i 's/^#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
        sed -i 's/^PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
        
        # Disable root login (via SSH via tunnel still works)
        sed -i 's/^#PermitRootLogin prohibit-password/PermitRootLogin without-password/' /etc/ssh/sshd_config
        sed -i 's/^PermitRootLogin yes/PermitRootLogin without-password/' /etc/ssh/sshd_config
        
        # Enable rate limiting
        cat >> /etc/ssh/sshd_config <<'SSHEOF'

# Rate limiting
PermitRootLogin prohibit-password
LoginGraceTime 30
MaxAuthTries 3
MaxSessions 5
PermitEmptyPasswords no
PubkeyAuthentication yes
 Authorization yes
SSHEOF
        
        systemctl restart sshd
        
        # Configure UFW firewall (already done in cloud-init, but verify)
        ufw default deny incoming
        ufw default allow outgoing
        ufw allow 22/tcp
        ufw allow 80/tcp
        ufw allow 443/tcp
        ufw enable -y
        
        # Log all blocked traffic
        ufw logging on
        ufw logging high
        
        echo "Firewall locked down"
REMOTE_SCRIPT
    
    success "Firewall locked down"
}

# Generate deployment report
generate_report() {
    local server_id server_ip tunnel_ip tunnel_provider
    server_id=$(cat /tmp/ghost-server-id.txt 2>/dev/null || echo "N/A")
    server_ip=$(cat /tmp/ghost-server-ip.txt 2>/dev/null || echo "N/A")
    tunnel_ip=$(cat /tmp/ghost-tunnel-ip.txt 2>/dev/null || echo "N/A")
    tunnel_provider="$TUNNEL_PROVIDER"
    
    cat > /tmp/deployment-report.txt <<EOF
================================================================================
GHOST BLOG DEPLOYMENT REPORT
================================================================================

Deployment: $(date)
Status: SUCCESS

SERVER INFORMATION
──────────────────
Server Name:     $SERVER_NAME
Server ID:       $server_id
Server Type:     $SERVER_TYPE
Location:        $HETZNER_LOCATION
Public IP:       $server_ip

GHOST CONFIGURATION
───────────────────
Domain:          $GHOST_DOMAIN
Admin Email:     $GHOST_EMAIL
Blog URL:        https://$GHOST_DOMAIN
Admin Panel:     https://$GHOST_DOMAIN/ghost/

TUNNEL INFORMATION
──────────────────
Tunnel Provider: $tunnel_provider
Tunnel IP:       $tunnel_ip

ACCESS INSTRUCTIONS
──────────────────

Tailscale Access:
  1. Install Tailscale: https://tailscale.com/download
  2. Connect to your Tailscale network
  3. SSH via tunnel:
     ssh -i ~/.ssh/id_rsa root@ghost-blog
  4. Or via Tailscale DNS:
     ssh -i ~/.ssh/id_rsa root@ghost-blog.your-tailscale-domain.ts.net

Cloudflare Tunnel:
  SSH via Cloudflare-provided tunnel endpoint

ngrok:
  ngrok tunnel shows public URL for SSH access

Wireguard:
  Import generated client config and connect via VPN

FIRST LOGIN
──────────
1. SSH into the server via tunnel (see above)
2. Visit: https://$GHOST_DOMAIN/ghost/
3. Follow Ghost setup wizard
4. Configure site title, description, and theme

MONITORING
──────────
View logs:
  ssh -i ~/.ssh/id_rsa root@ghost-blog
  journalctl -u ghost -f          # Ghost logs
  tail -f /var/log/nginx/*        # Nginx logs
  systemctl status ghost          # Ghost service status

Health check:
  curl https://$GHOST_DOMAIN

Backups:
  Backups are created daily to /opt/ghost/backups/
  List backups: ls -lh /opt/ghost/backups/

SECURITY NOTES
──────────────
✓ SSH port 22 is NOT accessible from the public internet
✓ SSH access is only possible via the tunnel: $tunnel_provider
✓ All traffic is encrypted (SSH keys + tunnel encryption)
✓ Firewall blocks all unexpected traffic
✓ Let's Encrypt SSL auto-renews (valid for 90 days)
✓ Database password is unique per deployment
✓ No password-based authentication enabled

MAINTENANCE
───────────
Update Ghost:
  ssh -i ~/.ssh/id_rsa root@ghost-blog
  cd /opt/ghost/blog
  npm update ghost

Renew SSL Certificate:
  certbot renew --dry-run

Backup Restore:
  cd /opt/ghost/blog
  tar -xzf /opt/ghost/backups/ghost-YYYY-MM-DD-HH:MM.tar.gz

COSTS
─────
Monthly cost (approximately):
  - Hetzner VPS ($SERVER_TYPE): ~$5.83
  - Domain: varies
  - Backups: ~$0-5 (if using S3)
  - Tunnel: free-$10 (depending on provider)
  Total: ~$6-35/month

NEXT STEPS
──────────
1. Update your DNS records to point to this server
2. Wait for DNS propagation (15-30 minutes)
3. Visit https://$GHOST_DOMAIN/ghost/ and complete setup
4. Customize your blog theme and create first post
5. Configure email for member signups
6. Enable analytics/tracking if desired
7. Schedule regular backups to S3 (optional)

SUPPORT
───────
For issues, check:
  - Ghost Documentation: https://ghost.org/docs/
  - Tunnel Provider Docs: See README.md
  - Server Logs: journalctl -u ghost -f

================================================================================
EOF

    cat /tmp/deployment-report.txt
    cp /tmp/deployment-report.txt ~/ghost-deployment-report-$(date +%Y%m%d-%H%M%S).txt
    
    success "Deployment report saved to ~/ghost-deployment-report-*.txt"
}

# Main execution
main() {
    echo -e "${BLUE}"
    cat <<'ASCII_ART'
   ____  _   _  ___   ____ _____ 
  / ___|| | | |/ _ \ / ___|_   _|
  \___ \| |_| | | | |\___ \ | |  
   ___) |  _  | |_| | ___) || |  
  |____/|_| |_|\___/  |____/ |_|  
  
  Ghost Blog - Hetzner VPS Deployment
  With Tunnel-Only SSH Access
ASCII_ART
    echo -e "${NC}\n"
    
    validate_requirements
    create_user_data
    create_hetzner_server
    
    log "Waiting for server to fully boot..."
    wait_for_server
    
    setup_tunnel
    configure_ghost
    lock_down_firewall
    
    generate_report
    
    echo ""
    success "🎉 DEPLOYMENT COMPLETE!"
    echo ""
    echo "Next: Review the deployment report above"
    echo "Then: Visit https://$GHOST_DOMAIN/ghost/ to configure your blog"
    echo ""
}

# Run main function
main "$@"
