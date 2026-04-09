#!/bin/bash
#
# Ghost Hetzner Deploy - Quick Reference
#
# This script provides a quick reference for common commands
#

cat <<'EOF'
╔══════════════════════════════════════════════════════════════════════════════╗
║                   GHOST HETZNER DEPLOY - QUICK REFERENCE                    ║
╚══════════════════════════════════════════════════════════════════════════════╝

📚 GETTING STARTED
──────────────────

1. First-time deployment:
   ./quick-deploy.sh

2. With specific settings:
   export HETZNER_TOKEN="..."
   export GHOST_DOMAIN="blog.example.com"
   export TUNNEL_PROVIDER="tailscale"
   ./deploy.sh

3. View deployment report:
   cat ~/ghost-deployment-report-*.txt

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🖥️  SERVER MANAGEMENT
────────────────────

Connect to server:
   ssh -i ~/.ssh/id_rsa root@ghost-blog

View dashboard:
   ./monitor.sh

Check status:
   ./monitor.sh status

View logs:
   ./monitor.sh logs ghost          # Ghost logs
   ./monitor.sh logs nginx          # Nginx logs
   ./monitor.sh logs postgresql     # PostgreSQL logs

View Ghost service logs:
   ./monitor.sh ghost-logs

Create manual backup:
   ./monitor.sh backup

Database info:
   ./monitor.sh db-info

SSL certificate info:
   ./monitor.sh ssl-info

Health check:
   ./monitor.sh health

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

💾 BACKUP & RESTORE
───────────────────

Restore from backup:
   ./restore.sh                    # Interactive restore
   ./restore.sh /path/to/backup    # Restore from specific file

List available backups:
   ssh root@ghost-blog "ls -lh /opt/ghost/backups/"

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🗑️  SERVER DELETION
──────────────────

Delete server permanently:
   export HETZNER_TOKEN="..."
   ./delete-server.sh

⚠️  WARNING: This is irreversible! All data will be deleted.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🔧 COMMON COMMANDS (on server)
──────────────────────────────

SSH to server:
   ssh -i ~/.ssh/id_rsa root@ghost-blog

Ghost service:
   systemctl status ghost
   systemctl restart ghost
   systemctl stop ghost
   systemctl start ghost

View Ghost logs:
   journalctl -u ghost -f
   journalctl -u ghost -n 100

Update Ghost:
   cd /opt/ghost/blog
   npm update

Database commands:
   sudo -u postgres psql -d ghost_production
   \dt                    # List tables
   \q                     # Quit

PostgreSQL backups:
   sudo -u postgres pg_dump ghost_production > backup.sql

Nginx check:
   nginx -t               # Test config
   systemctl restart nginx

SSL renewal:
   certbot renew --dry-run
   certbot renew

View backups:
   ls -lh /opt/ghost/backups/

System info:
   df -h                  # Disk usage
   free -h                # Memory usage
   uptime                 # System uptime
   ps aux                 # Running processes

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📡 TUNNEL ACCESS
────────────────

Tailscale:
   SSH via DNS:        ssh -i ~/.ssh/id_rsa root@ghost-blog
   SSH via IP:         ssh -i ~/.ssh/id_rsa root@TAILSCALE_IP

Cloudflare:
   SSH via tunnel URL: ssh -p 443 root@tunnel.example.com

ngrok:
   Get current URL:    ngrok tunnels list
   SSH via URL:        ssh -p 443 root@tcp-tunnel.ngrok.io

WireGuard:
   Connect:            wg-quick up ~/wg-client.conf
   SSH via VPN:        ssh -i ~/.ssh/id_rsa root@10.0.0.1

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📝 FILE LOCATIONS (on server)
─────────────────────────────

Ghost installation:       /opt/ghost/blog
Ghost content:            /srv/ghost
Ghost config:             /etc/ghost/config.production.json
Nginx config:             /etc/nginx/sites-available/ghost
PostgreSQL:               /var/lib/postgresql/data
Backups:                  /opt/ghost/backups/
SSL certificates:         /etc/letsencrypt/live/DOMAIN/
Logs:                     /var/log/

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🌐 ACCESSING YOUR BLOG
──────────────────────

Blog:        https://your-domain.com
Admin:       https://your-domain.com/ghost/
API:         https://your-domain.com/ghost/api/

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📖 DOCUMENTATION
────────────────

README.md                 - Overview and features
INSTALLATION.md           - Step-by-step installation guide
TROUBLESHOOTING.md        - Common issues and solutions
DOCKER-ALTERNATIVE.md     - Docker Compose alternative

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

💰 MONITORING COSTS
───────────────────

Hetzner VPS:
   cx11 (1GB):      €2/month    (~$2.20)
   cx21 (4GB):      €5.83/month (~$6.40)
   cx31 (8GB):      €11.66/month(~$12.80)

Tunnel (varies):
   Tailscale:       Free-$10/month
   Cloudflare:      Free
   ngrok:           Free (limited)
   WireGuard:       Free (self-hosted)

Backups:
   Local storage:   Included
   S3 storage:      ~$0.03/GB/month

Monthly total: ~$6-35 depending on choices

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

⚡ PERFORMANCE TIPS
───────────────────

1. Enable CDN (Cloudflare): Free DDoS + caching
2. Optimize images: Ghost Media plugin or ImageOptim
3. Use Nginx full page caching: Improves 10x performance
4. Enable Gzip: Already enabled by default
5. Monitor with New Relic: Free tier monitoring
6. Database optimization: Run daily VACUUM

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🔒 SECURITY CHECKLIST
─────────────────────

✓ SSH via tunnel only (not public)
✓ Firewall blocking all unnecessary ports
✓ SSL/TLS with auto-renewal
✓ Database password-protected
✓ Regular automated backups
✓ Updates enabled (auto-security patches)
✓ Ghost admin password strong
✓ Enable 2FA on tunnel provider account

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

❓ TROUBLESHOOTING FIRST STEPS
──────────────────────────────

1. Check service status:          ./monitor.sh status
2. View recent logs:              ./monitor.sh logs
3. Check SSH connection:          ./monitor.sh connect
4. Verify blog is online:         ./monitor.sh health
5. See full troubleshooting:      cat TROUBLESHOOTING.md

For detailed help, see TROUBLESHOOTING.md

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

❤️  Need help? Check out:
   - Ghost Documentation: https://ghost.org/docs/
   - Hetzner Support: https://support.hetzner.com/
   - Tunnel docs: See INSTALLATION.md

EOF
