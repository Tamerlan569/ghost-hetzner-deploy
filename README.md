# Ghost Blog Platform - Hetzner VPS One-Click Deployment

Deploy Ghost blog platform on a Hetzner VPS with zero public SSH exposure. All access through secure tunnels only.

## Features

✅ **Automated Setup**: Single script handles everything
✅ **Security First**: No public SSH access, firewall hardening
✅ **Multiple Tunnel Options**: Tailscale, Cloudflare Tunnel, ngrok, or Wireguard
✅ **Ghost Optimized**: Node.js, PostgreSQL, Nginx configured
✅ **SSL/TLS**: Automatic HTTPS with Let's Encrypt
✅ **Auto-Backups**: Daily backups to S3 or local storage
✅ **Monitoring**: Health checks and logging

## Supported Tunnel Providers

| Provider | Price | Best For | Setup |
|----------|-------|----------|-------|
| **Tailscale** | Free (+ paid) | Most secure, best UX | Easiest |
| **Cloudflare Tunnel** | Free | DNS integration | Good for existing CF users |
| **ngrok** | Free (limited) | Quick testing | Simplest |
| **Wireguard** | Free | Self-hosted control | Most control |

## Prerequisites

- Hetzner Cloud Account ([create one](https://www.hetzner.cloud/?ref=g4Xb9qZbBk))
- Hetzner API Token
- Cloud-init compatible OS (Ubuntu 20.04+ recommended)
- Tunnel provider account (choose one)
- DNS domain (for Tailscale/Cloudflare)

## Quick Start

### 1. Set Environment Variables

```bash
export HETZNER_TOKEN="your-hetzner-api-token"
export TUNNEL_PROVIDER="tailscale"  # or cloudflare, ngrok, wireguard
export GHOST_EMAIL="admin@example.com"
export GHOST_DOMAIN="blog.example.com"
export SSH_KEY_PATH="$HOME/.ssh/id_rsa.pub"
export TAILSCALE_AUTH_KEY="tskey-..."  # Only needed for Tailscale
```

### 2. Run Deployment Script

```bash
chmod +x deploy.sh
./deploy.sh
```

### 3. Access Your Blog

**Via Tailscale:**
```bash
ssh -i ~/.ssh/id_rsa root@ghost-blog  # Using Tailscale DNS
```

**Via Cloudflare Tunnel:**
```bash
# SSH through tunnel URL (provided in output)
ssh -v -p 443 root@tunnel.example.com
```

## Deployment Architecture

```
┌─────────────────────────────────────────────┐
│  Your Local Machine                         │
│  (SSH Client)                               │
└──────────────┬──────────────────────────────┘
               │
        ┌──────▼─────────┐
        │ Tunnel Provider │
        │ (Secure Tunnel) │
        └──────┬──────────┘
               │
┌──────────────▼──────────────────────────────┐
│  Hetzner VPS                                │
│  ┌──────────────────────────────────────┐   │
│  │ Firewall (iptables)                  │   │
│  │ - SSH: 0.0.0.0/0 BLOCKED             │   │
│  │ - HTTP/HTTPS: ALL allowed            │   │
│  │ - SSH via tunnel: ALLOWED            │   │
│  └──────┬───────────────────────────────┘   │
│         │                                    │
│  ┌──────▼───────────────────────────────┐   │
│  │ Tunnel Client (Tailscale/CF/etc)     │   │
│  │ Keeps connection active              │   │
│  └──────┬───────────────────────────────┘   │
│         │                                    │
│  ┌──────▼───────────────────────────────┐   │
│  │ SSH Server (Port 22)                 │   │
│  │ Only accessible via tunnel           │   │
│  └──────┬───────────────────────────────┘   │
│         │                                    │
│  ┌──────▼───────────────────────────────┐   │
│  │ Ghost (Node.js + PostgreSQL)         │   │
│  │ Running on 127.0.0.1:2368            │   │
│  └──────┬───────────────────────────────┘   │
│         │                                    │
│  ┌──────▼───────────────────────────────┐   │
│  │ Nginx (Reverse Proxy)                │   │
│  │ 80 → 443, 443 → Ghost                │   │
│  │ Let's Encrypt SSL                    │   │
│  └──────────────────────────────────────┘   │
└─────────────────────────────────────────────┘
```

## File Structure

```
ghost-hetzner-deploy/
├── deploy.sh                    # Main deployment script
├── install-tunnel.sh            # Tunnel provider installation
├── configure-ghost.sh           # Ghost configuration
├── setup-firewall.sh            # Firewall hardening
├── setup-ssl.sh                 # SSL/TLS setup
├── backup-setup.sh              # Backup configuration
├── cloud-init.yml               # Cloud-init user data
├── nginx-ghost.conf             # Nginx configuration
├── supervisord-ghost.conf       # Process supervision
├── backup.sh                    # Backup script (runs daily)
├── health-check.sh              # Health monitoring
└── README.md                    # This file
```

## Configuration

### Environment Variables

```bash
# Required
HETZNER_TOKEN                  # Hetzner Cloud API token
TUNNEL_PROVIDER                # tailscale, cloudflare, ngrok, wireguard
GHOST_DOMAIN                   # Domain for Ghost blog
GHOST_EMAIL                    # Admin email for SSL/monitoring

# Optional
HETZNER_LOCATION              # Default: nbg1 (Nuremberg)
SERVER_TYPE                   # Default: cx21 (2 vCPU, 4GB RAM)
SSH_KEY_PATH                  # Default: ~/.ssh/id_rsa.pub
BACKUP_S3_BUCKET              # For S3 backups
BACKUP_S3_KEY                 # AWS access key
BACKUP_S3_SECRET              # AWS secret key

# Tunnel-specific
TAILSCALE_AUTH_KEY            # For Tailscale
CLOUDFLARE_TUNNEL_TOKEN       # For Cloudflare
NGROK_AUTH_TOKEN              # For ngrok
WIREGUARD_SUBNET              # For Wireguard (default: 10.0.0.0/24)
```

## Security Features

✅ **SSH Hardening**
- Key-based authentication only, no passwords
- Accessible only via tunnel
- Rate limiting enabled
- Failed login timeout

✅ **Firewall Rules**
- All incoming traffic blocked except tunnel & web
- SSH port 22: Blocked from public internet
- HTTP/HTTPS: Open to world (Ghost content)
- Outbound: Allowed for updates/backups

✅ **SSL/TLS**
- Automatic Let's Encrypt with certbot
- Auto-renewal via systemd timer
- HSTS headers enabled

✅ **Process Security**
- Ghost runs as non-root `ghost` user
- PostgreSQL password-protected
- Secret keys stored in `/etc/ghost/secrets`

✅ **Monitoring**
- Systemd service with auto-restart
- Daily health checks
- Notification on failures

## Tunnel Provider Setup

### Tailscale (Recommended)

1. Create Tailscale account: https://login.tailscale.com/start
2. Generate auth key:
   ```bash
   # Login → Settings → Keys → Generate auth key
   # Save as TAILSCALE_AUTH_KEY
   ```
3. Access via: `ssh root@ghost-blog` (using Tailscale DNS)

**Pros**: Easy, secure, no public exposure, free tier generous
**Cons**: Requires separate account

### Cloudflare Tunnel

1. Add domain to Cloudflare
2. Create tunnel:
   ```bash
   cloudflared login
   cloudflared tunnel create ghost-blog
   ```
3. Get tunnel token and configure

**Pros**: Free, integrates with Cloudflare, includes DNS
**Cons**: Requires Cloudflare setup

### ngrok

1. Sign up: https://ngrok.com
2. Get auth token: https://dashboard.ngrok.com/keys
3. Set `NGROK_AUTH_TOKEN`

**Pros**: Simplest, fastest setup
**Cons**: Limited free tier, not ideal for production

### Wireguard (Self-Hosted)

1. Pre-installed on server
2. Client config generated automatically
3. Import to WireGuard app

**Pros**: Full control, very fast, secure
**Cons**: Requires manual client setup

## Post-Deployment

### First Login

```bash
# Access tunnel (varies by provider)
ssh -i ~/.ssh/id_rsa root@ghost-blog

# Check Ghost status
systemctl status ghost

# View logs
journalctl -u ghost -f

# Visit admin panel
# https://your-blog.com/ghost/
```

### Configure Ghost

1. Navigate to `https://your-blog.com/ghost/`
2. Set up admin account
3. Configure site title, description, etc.
4. Customize theme and settings

### Backup & Restore

```bash
# Manual backup
/opt/ghost/backup.sh

# List backups
ls -lh /opt/ghost/backups/

# Restore from backup
/opt/ghost/restore.sh /opt/ghost/backups/ghost-YYYY-MM-DD-HH:MM.tar.gz

# Enable S3 backups (optional)
export BACKUP_S3_BUCKET="my-bucket"
export BACKUP_S3_KEY="..."
export BACKUP_S3_SECRET="..."
systemctl restart ghost-backup.timer
```

### Monitoring & Logs

```bash
# Ghost logs
journalctl -u ghost -f

# PostgreSQL logs
journalctl -u postgresql -f

# Nginx access/error logs
tail -f /var/log/nginx/ghost-*.log

# Firewall logs
tail -f /var/log/ufw.log

# Tunnel logs
journalctl -u ghost-tunnel -f  # Varies by provider
```

## Troubleshooting

### Can't SSH via tunnel

```bash
# Check tunnel service status
systemctl status ghost-tunnel

# Restart tunnel
systemctl restart ghost-tunnel

# View tunnel logs
journalctl -u ghost-tunnel -n 50

# Test connectivity
ping ghost-blog  # Tailscale
```

### Ghost not starting

```bash
# Check service
systemctl status ghost

# View logs
journalctl -u ghost -f

# Manual start attempt
cd /opt/ghost && npm start

# Check port 2368
netstat -tlnp | grep 2368
```

### SSL certificate issues

```bash
# Renew Let's Encrypt
certbot renew --dry-run

# Manual renewal
certbot renew --force-renewal

# Check expiry
ssl-cert-check -c /etc/letsencrypt/live/YOUR-DOMAIN/cert.pem
```

### Firewall blocking traffic

```bash
# Check firewall status
ufw status verbose

# Temporarily disable (not recommended)
ufw disable

# View rules
iptables -L -v -n

# Check if port is listening
ss -tlnp | grep :80
ss -tlnp | grep :443
```

## Cost Estimation

**Monthly costs (USD):**

| Component | Cost |
|-----------|------|
| **Hetzner VPS (cx21)** | $5.83 |
| **Domain** | $0-15 |
| **Tunnel (Tailscale)** | Free-$10 |
| **Backups to S3** | $0-5 |
| **SSL Cert** | Free (Let's Encrypt) |
| | **~$6-35/month** |

## Advanced Usage

### Scale to Multiple Machines

```bash
# Deploy load balancer
./deploy.sh --deployment lb

# Deploy multiple Ghost instances
for i in 1 2 3; do
  GHOST_INSTANCE=$i ./deploy.sh --deployment instance
done
```

### Custom Domain/DNS

```bash
# Use Tailscale DNS
tailscale set-dns --accept-routes

# Or use traditional DNS
# Point A record to Hetzner IP (or Cloudflare tunnel endpoint)
```

### Database Backups to S3

```bash
export BACKUP_S3_BUCKET="my-backup-bucket"
export BACKUP_S3_KEY="AKIA..."
export BACKUP_S3_SECRET="..."
./backup-setup.sh
```

## Security Best Practices

✅ **DO:**
- Keep system updated regularly
- Rotate SSH keys periodically
- Use strong passwords for Ghost admin
- Enable 2FA on tunnel provider account
- Monitor logs regularly
- Use Let's Encrypt auto-renewal
- Keep backups in multiple locations
- Use VPN/tunnel for all SSH access

❌ **DON'T:**
- Open SSH port 22 to public internet
- Use password authentication
- Share SSH keys
- Disable SSL/TLS
- Skip backups
- Ignore security updates
- Store secrets in code
- Use weak tunnel provider credentials

## Uninstall

```bash
# Remove Ghost (keep data)
systemctl stop ghost
apt remove ghost-cli

# Full cleanup (DELETE DATA)
rm -rf /opt/ghost
rm -rf /srv/ghost
```

## Support & Contributing

- **Issues**: Report bugs in GitHub issues
- **Discussions**: Feature requests in Discussions
- **Contributing**: PRs welcome, follow conventional commits
- **License**: MIT

## Changelog

### v1.0.0 (2026-04-09)
- Initial release
- Support for Tailscale, Cloudflare, ngrok, Wireguard
- Automated Ghost installation and configuration
- Firewall hardening and SSL setup
- Daily backups with optional S3 support
- Health monitoring and logging

## Resources

- [Ghost Documentation](https://ghost.org/docs/)
- [Hetzner Cloud API](https://docs.hetzner.cloud/)
- [Tailscale Documentation](https://tailscale.com/kb/)
- [Cloudflare Tunnel Docs](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/)
- [Let's Encrypt](https://letsencrypt.org/)
