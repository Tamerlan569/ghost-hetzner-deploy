# Troubleshooting Guide

## Common Issues and Solutions

### 1. Deployment Issues

#### "HETZNER_TOKEN: command not found"

**Problem:** Environment variable not set

**Solution:**
```bash
export HETZNER_TOKEN="your-actual-token"
echo $HETZNER_TOKEN  # Verify it's set
./deploy.sh
```

#### "jq: command not found"

**Problem:** jq utility not installed

**Solution:**
```bash
# macOS
brew install jq

# Ubuntu/Debian
sudo apt-get install jq

# CentOS/RHEL
sudo yum install jq

# Then retry
./deploy.sh
```

#### "Server failed to become ready (timeout after 5 minutes)"

**Problem:** Cloud-init taking too long or failed

**Solution:**
1. Check Hetzner Console: https://console.hetzner.cloud/projects/*/servers
2. Wait another 2-3 minutes (cloud-init can be slow)
3. SSH manually to check:
   ```bash
   ssh -i ~/.ssh/id_rsa root@SERVER_IP
   cat /var/log/cloud-init-output.log
   ```
4. If cloud-init failed, you can run commands manually on the server

#### "HTTP 401: Authorization denied"

**Problem:** Invalid Hetzner API token

**Solution:**
1. Get new token: https://console.hetzner.cloud/projects/*/security/tokens
2. Verify token format (should be ~64 characters)
3. Copy **WITHOUT** any extra spaces
4. Try again:
   ```bash
   export HETZNER_TOKEN="new-token"
   ./deploy.sh
   ```

### 2. SSH/Tunnel Issues

#### Can't SSH to server at all

**Problem:** Tunnel not connected or SSH not accessible

**Solution:**

**For Tailscale:**
```bash
# Verify Tailscale is running locally
tailscale status

# Try pinging the host
ping ghost-blog.your-tailscale-domain.ts.net

# List all devices
tailscale list
```

**For Cloudflare:**
```bash
# Check tunnel is active
ssh -v -p 443 root@your-tunnel-url

# View tunnel logs
cloudflared tunnel logs ghost-blog
```

**For ngrok:**
```bash
# Check ngrok process on server
ssh -v tcp://your-ngrok-url:port

# View ngrok session
ngrok sessions
```

**For Wireguard:**
```bash
# Verify WireGuard connection
wg show

# Test connection
ping 10.0.0.1  # Server VPN IP
```

#### "Connection refused"

**Problem:** SSH service not running

**Solution:**
```bash
# Try another tunnel to verify server is online
# Then SSH and restart SSH
ssh root@SERVER_IP "systemctl restart sshd"

# Or access via Hetzner console and manually restart
```

#### "Permission denied (publickey)"

**Problem:** Wrong SSH key being used

**Solution:**
```bash
# Verify SSH key
ssh -i /path/to/correct/key root@ghost-blog

# Or set default
export SSH_KEY_PATH="/path/to/your/id_rsa"
ssh -i "$SSH_KEY_PATH" root@ghost-blog
```

#### SSH timeout / hangs

**Problem:** Firewall blocking connection

**Solution:**
```bash
# Check server firewall status via Hetzner console
ssh root@SERVER_IP ufw status

# If enabled, check rules
ssh root@SERVER_IP ufw show added

# Disable temporarily for testing
ssh root@SERVER_IP sudo ufw disable
```

### 3. Ghost Issues

#### "Ghost service won't start"

**Problem:** Process failing immediately

**Solution:**
```bash
# SSH to server
ssh root@ghost-blog

# Check logs
journalctl -u ghost -n 50

# Common issues:
# - Port already in use
netstat -tlnp | grep 2368

# - Node modules not installed
cd /opt/ghost/blog
npm install

# - Config file corrupt
cat /etc/ghost/config.production.json | jq .

# Try manual start
cd /opt/ghost/blog
npm start
```

#### "Connection refused" on localhost:2368

**Problem:** Ghost not listening on port 2368

**Solution:**
```bash
# Check if process is running
ssh root@ghost-blog "ps aux | grep -i ghost | grep -v grep"

# Check logs for errors
ssh root@ghost-blog "journalctl -u ghost -f"

# Check port is listening
ssh root@ghost-blog "netstat -tlnp | grep 2368"

# If not listening, check config
ssh root@ghost-blog "cat /etc/ghost/config.production.json"
```

#### Blog shows "502 Bad Gateway"

**Problem:** Nginx can't reach Ghost backend

**Solution:**
```bash
# Check Ghost is running
ssh root@ghost-blog "systemctl status ghost"

# Check Ghost port
ssh root@ghost-blog "netstat -tlnp | grep node"

# Restart Nginx
ssh root@ghost-blog "systemctl restart nginx"

# Check Nginx logs
ssh root@ghost-blog "tail -20 /var/log/nginx/error.log"
```

#### "Database error" in Ghost

**Problem:** PostgreSQL issue

**Solution:**
```bash
# Check PostgreSQL status
ssh root@ghost-blog "systemctl status postgresql"

# Check connection
ssh root@ghost-blog "psql -U ghost_user -d ghost_production -c 'SELECT 1;'"

# Check logs
ssh root@ghost-blog "journalctl -u postgresql -n 30"

# If database corrupted
ssh root@ghost-blog "sudo -u postgres psql -d ghost_production -c 'REINDEX DATABASE ghost_production;'"
```

### 4. SSL/HTTPS Issues

#### "404 - Page not found" on HTTPS

**Problem:** SSL certificate not installed or cert doesn't match domain

**Solution:**
```bash
# Check certificate status
ssh root@ghost-blog "certbot certificates"

# Check domain matches
ssh root@ghost-blog "grep -i domain /etc/ghost/config.production.json"

# Renew certificate
ssh root@ghost-blog "certbot renew --force-renewal"

# Restart Nginx
ssh root@ghost-blog "systemctl restart nginx"
```

#### "SSL_ERROR_RX_RECORD_TOO_LONG"

**Problem:** HTTP being served on HTTPS port

**Solution:**
```bash
# Check Nginx config
ssh root@ghost-blog "nginx -t"

# Check port is correct
ssh root@ghost-blog "netstat -tlnp | grep nginx"

# Common fix: Nginx serving plain HTTP on 443
ssh root@ghost-blog "curl http://localhost:443/"
```

#### Certificate renewal fails

**Problem:** Certbot not running correctly

**Solution:**
```bash
# Manual renewal
ssh root@ghost-blog "certbot renew --dry-run"

# Check timer
ssh root@ghost-blog "systemctl status certbot.timer"

# View logs
ssh root@ghost-blog "journalctl -u certbot -f"
```

### 5. Backup/Restore Issues

#### Backup not running

**Problem:** Backup timer didn't execute

**Solution:**
```bash
# Check backup timer status
ssh root@ghost-blog "systemctl status ghost-backup.timer"

# Check backup timer is enabled
ssh root@ghost-blog "systemctl is-enabled ghost-backup.timer"

# View backup log
ssh root@ghost-blog "journalctl -u ghost-backup.service -f"

# Manual backup
ssh root@ghost-blog "/usr/local/bin/backup-ghost.sh"
```

#### Backup file too large

**Problem:** Limited disk space

**Solution:**
```bash
# Check disk usage
ssh root@ghost-blog "df -h /"

# List large backups
ssh root@ghost-blog "du -sh /opt/ghost/backups/*"

# Delete old backups manually
ssh root@ghost-blog "rm /opt/ghost/backups/ghost-2024-01-*.tar.gz"

# Or enable S3 backups to external storage
```

#### Restore fails

**Problem:** Backup file corrupted or restore script issue

**Solution:**
```bash
# Verify backup integrity
ssh root@ghost-blog "tar -tzf /opt/ghost/backups/ghost-YYYY-MM-DD.tar.gz > /dev/null && echo OK"

# Check disk space before restoring
ssh root@ghost-blog "du -sh /opt/ghost/backups/ghost-YYYY-MM-DD.tar.gz"
ssh root@ghost-blog "df -h /opt/ghost"

# Ensure destination writable
ssh root@ghost-blog "ls -ld /opt/ghost /srv/ghost"

# Try restore with more debugging
./restore.sh /opt/ghost/backups/ghost-YYYY-MM-DD.tar.gz
```

### 6. Performance Issues

#### High CPU usage

**Problem:** Ghost or PostgreSQL consuming too much CPU

**Solution:**
```bash
# Check top processes
ssh root@ghost-blog "ps aux --sort=-%cpu | head -10"

# Check if Ghost is stuck
ssh root@ghost-blog "systemctl status ghost"

# Restart Ghost
ssh root@ghost-blog "systemctl restart ghost"

# Check database queries
ssh root@ghost-blog "sudo -u postgres psql -d ghost_production -c 'SELECT * FROM pg_stat_activity;'"
```

#### High memory usage

**Problem:** Memory leak or insufficient RAM

**Solution:**
```bash
# Check memory
ssh root@ghost-blog "free -h"

# Check top consumers
ssh root@ghost-blog "ps aux --sort=-%mem | head -10"

# If consistently high, upgrade server
# Contact Hetzner support to upgrade cx21 to cx31 (8GB RAM)

# Temporary: Restart Ghost
ssh root@ghost-blog "systemctl restart ghost"
```

#### Slow website

**Problem:** Performance degradation

**Solution:**
```bash
# Check load
ssh root@ghost-blog "uptime"

# Check Ghost configuration
ssh root@ghost-blog "cat /etc/ghost/config.production.json"

# Verify database indexes
ssh root@ghost-blog "sudo -u postgres psql -d ghost_production -c '\d+'"

# Check Nginx cache
ssh root@ghost-blog "curl -i https://blog.example.com | grep -i cache"

# Enable CDN (Cloudflare)
# Update DNS to point to Cloudflare, benefits: DDoS protection, global caching
```

### 7. Firewall Issues

#### Traffic being blocked

**Problem:** UFW or iptables blocking legitimate traffic

**Solution:**
```bash
# Check firewall rules
ssh root@ghost-blog "sudo ufw status verbose"

# Check if service allowed
ssh root@ghost-blog "sudo ufw allow 80/tcp"
ssh root@ghost-blog "sudo ufw allow 443/tcp"

# View all rules
ssh root@ghost-blog "sudo iptables -L -v -n"

# If completely blocked (can't connect to anything)
# Use Hetzner console → Access → Rescue mode → Fix iptables
```

#### Can't access blog from certain networks

**Problem:** ISP or network blocking traffic

**Solution:**
```bash
# Test DNS resolution
nslookup blog.example.com

# Test from different networks (mobile hotspot)
# Use proxy/VPN to verify Ghost is accessible

# Check Ghost logs for actual requests
ssh root@ghost-blog "tail -f /var/log/nginx/access.log"
```

### 8. Monitoring & Logs

#### "No logs available"

**Problem:** Journalctl not logging

**Solution:**
```bash
# Check if journald is running
ssh root@ghost-blog "systemctl status systemd-journald"

# Check log storage
ssh root@ghost-blog "du -sh /var/log/journal"

# Enable persistent logging
ssh root@ghost-blog "mkdir -p /var/log/journal && systemctl restart systemd-journald"

# View logs
ssh root@ghost-blog "journalctl -u ghost -n 100"
```

#### Lost old logs

**Problem:** Logs rotated or deleted

**Solution:**
```bash
# Check log retention
ssh root@ghost-blog "journalctl --disk-usage"

# Change retention
ssh root@ghost-blog "journalctl --vacuum-size=500M"

# For application-level logging, use external service like:
# - Datadog
# - New Relic
# - CloudWatch
```

## Getting Help

If none of these solutions work:

1. **Check Hetzner Status**: https://www.hetzner-status.de/
2. **Ghost Documentation**: https://ghost.org/docs/
3. **Tunnel Provider Support**:
   - Tailscale: https://tailscale.com/contact
   - Cloudflare: https://support.cloudflare.com/
   - ngrok: https://ngrok.com/contact
4. **Server Logs**: Collect all logs and share
5. **Community**: Post on Ghost Forum, Hetzner Community

### Collecting Debug Information

Before seeking help, collect this info:

```bash
ssh root@ghost-blog <<'EOF'
echo "=== System Info ==="
uname -a
echo ""
echo "=== Disk Usage ==="
df -h
echo ""
echo "=== Memory ==="
free -h
echo ""
echo "=== Ghost Status ==="
systemctl status ghost --no-pager
echo ""
echo "=== Recent Ghost Logs ==="
journalctl -u ghost -n 50
echo ""
echo "=== Nginx Status ==="
systemctl status nginx --no-pager
echo ""
echo "=== PostgreSQL Status ==="
systemctl status postgresql --no-pager
echo ""
echo "=== Network Connections ==="
netstat -tlnp
EOF
```

Save output and share with support.
