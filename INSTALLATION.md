# Installation Guide

## Prerequisites

Before starting, ensure you have:

1. **Hetzner Cloud Account**
   - Create at: https://www.hetzner.cloud/?ref=g4Xb9qZbBk
   - Generate API token: https://console.hetzner.cloud/projects/*/security/tokens
   - Minimum €5 account balance (for the server)

2. **SSH Key Pair**
   ```bash
   # If you don't have one:
   ssh-keygen -t ed25519 -f ~/.ssh/id_rsa -N ""
   ```

3. **Required Tools** (on your local machine)
   ```bash
   # macOS
   brew install curl jq openssh
   
   # Ubuntu/Debian
   sudo apt-get install curl jq openssh-client
   
   # Windows (WSL2 recommended)
   wsl --install Ubuntu-22.04
   # Then same as Ubuntu
   ```

4. **Tunnel Provider Account** (choose one)
   - **Tailscale** (recommended): https://login.tailscale.com/start
   - **Cloudflare**: https://dash.cloudflare.com/ (+ domain added)
   - **ngrok**: https://ngrok.com/
   - **Wireguard**: No account needed (self-hosted)

5. **DNS Domain** (optional but recommended)
   - Can use any registrar (Namecheap, GoDaddy, etc.)
   - Or use Cloudflare DNS

## Option 1: Interactive Quick Deploy (Recommended)

```bash
cd ghost-hetzner-deploy
chmod +x quick-deploy.sh
./quick-deploy.sh
```

Follow the interactive prompts and the script handles everything.

## Option 2: Environment Variable Deployment

### 1. Generate SSH Key (if needed)

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_rsa -N ""
cat ~/.ssh/id_rsa.pub
```

### 2. Set Environment Variables

```bash
# Hetzner
export HETZNER_TOKEN="your-token-from-hetzner-console"

# Ghost Configuration
export GHOST_DOMAIN="blog.example.com"
export GHOST_EMAIL="admin@example.com"

# SSH Key
export SSH_KEY_PATH="$HOME/.ssh/id_rsa.pub"

# Choose tunnel provider
export TUNNEL_PROVIDER="tailscale"  # Options: tailscale, cloudflare, ngrok, wireguard

# For Tailscale (get from https://login.tailscale.com/admin/settings/keys)
export TAILSCALE_AUTH_KEY="tskey-..."

# [Optional] For other providers
# export CLOUDFLARE_TUNNEL_TOKEN="..."
# export NGROK_AUTH_TOKEN="..."

# [Optional] Hetzner location and server type
export HETZNER_LOCATION="nbg1"      # nbg1, fsn1, hel1, etc.
export SERVER_TYPE="cx21"           # cx11, cx21, cx31, cx41
```

### 3. Run Deployment

```bash
cd ghost-hetzner-deploy
chmod +x deploy.sh
./deploy.sh
```

## Tunnel Provider Setup Details

### Tailscale (Easiest)

1. **Create Account**
   - Go to https://login.tailscale.com/start
   - Sign up with Google, GitHub, or email
   - (Free tier: 3 users, 100 devices)

2. **Generate Auth Key**
   ```bash
   # In Tailscale admin console:
   # https://login.tailscale.com/admin/settings/keys
   # Click "Generate auth key..."
   # Select: One-time key, Reusable (optional)
   # Save the key: tskey-client-...
   ```

3. **Use in Deployment**
   ```bash
   export TAILSCALE_AUTH_KEY="tskey-..."
   ```

4. **Access Server**
   ```bash
   # Install Tailscale on local machine:
   # https://tailscale.com/download
   
   # Then SSH via Tailscale DNS:
   ssh -i ~/.ssh/id_rsa root@ghost-blog
   ```

**Advantages:**
- ✅ Easiest setup
- ✅ Secure by default (all traffic encrypted)
- ✅ Works on any network (VPN-friendly)
- ✅ Free tier generous
- ✅ Excellent UX
- ✅ Automatic DNS

**Disadvantages:**
- ❌ Requires separate account

---

### Cloudflare Tunnel

1. **Prerequisites**
   - Domain must be on Cloudflare
   - Cloudflare account created

2. **Create Tunnel**
   ```bash
   # In Cloudflare Zero Trust dashboard:
   # https://one.dash.cloudflare.com/
   # Networks → Tunnels → Create tunnel
   # Name: ghost-blog
   # Get token: eyJhIjog...
   ```

3. **Use in Deployment**
   ```bash
   export TUNNEL_PROVIDER="cloudflare"
   export CLOUDFLARE_TUNNEL_TOKEN="eyJhIjog..."
   ```

4. **Access Server**
   ```bash
   # Via Cloudflare-provided tunnel URL
   ssh -p 443 root@tunnel.example.com
   ```

**Advantages:**
- ✅ Free tier included
- ✅ Integrates with Cloudflare DNS
- ✅ Good DDoS protection
- ✅ No public IP exposure

**Disadvantages:**
- ❌ Requires Cloudflare for DNS
- ❌ More complex setup
- ❌ Slower than direct connection

---

### ngrok

1. **Create Account**
   - https://ngrok.com/
   - Free tier gives 1 tunnel

2. **Get Auth Token**
   ```bash
   # In ngrok dashboard:
   # https://dashboard.ngrok.com/auth/your-authtoken
   # Copy token: y_...
   ```

3. **Use in Deployment**
   ```bash
   export TUNNEL_PROVIDER="ngrok"
   export NGROK_AUTH_TOKEN="y_..."
   ```

4. **Access Server**
   ```bash
   # ngrok assigns random URL:
   # tcp-tunnel.ngrok.io
   ssh -p 443 root@tcp-tunnel.ngrok.io
   ```

**Advantages:**
- ✅ Simplest to set up
- ✅ Works everywhere
- ✅ Free tier easy to use

**Disadvantages:**
- ❌ Limited free tier (1 tunnel, 40 connections/minute)
- ❌ Random URLs assigned
- ❌ Not ideal for production
- ❌ Slower connections

---

### Wireguard (Self-Hosted)

1. **No Account Needed**
   - Uses open-source Wireguard VPN
   - Server generates keys

2. **Keys Generated Automatically**
   - Server creates `/etc/wireguard/wg0.conf`
   - Client config `~/wg-client.conf` generated

3. **Use in Deployment**
   ```bash
   export TUNNEL_PROVIDER="wireguard"
   ```

4. **Access from Local Machine**
   ```bash
   # Install Wireguard client:
   # macOS: brew install wireguard-tools
   # Linux: sudo apt install wireguard
   # Windows: Download from https://www.wireguard.com/install/
   
   # Copy client config from server:
   scp -i ~/.ssh/id_rsa root@SERVER_IP:/etc/wireguard/client-wg0.conf ~/.config/wireguard/
   
   # Connect:
   wg-quick up ~/config/wireguard/client-wg0.conf
   
   # SSH via tunnel:
   ssh -i ~/.ssh/id_rsa root@10.0.0.1
   ```

**Advantages:**
- ✅ Full control
- ✅ No dependency on external services
- ✅ Very fast (kernel-level)
- ✅ Open source
- ✅ No account needed

**Disadvantages:**
- ❌ More complex setup
- ❌ Manual client configuration
- ❌ No automatic DNS

---

## Troubleshooting Installation

### "Hetzner API Token invalid"

```bash
# Check token format and permissions
curl -H "Authorization: Bearer $HETZNER_TOKEN" \
  https://api.hetzner.cloud/v1/account/billing/information
```

**Fix:**
- Verify token at: https://console.hetzner.cloud/projects/*/security/tokens
- Token starts with: `L...` (around 64 characters)
- Copy entire token without spaces

### "SSH key not found"

```bash
# Generate new key
ssh-keygen -t ed25519 -f ~/.ssh/id_rsa -N ""

# Or specify existing key
export SSH_KEY_PATH="/path/to/your/public/key"
```

### "jq command not found"

```bash
# macOS
brew install jq

# Ubuntu
sudo apt-get install jq

# Windows (WSL)
sudo apt-get install jq
```

### "Hetzner rate limit exceeded"

The script may be making too many API calls. Wait 60 seconds and try again:

```bash
sleep 60
./deploy.sh
```

### "Server isn't becoming ready"

Check Hetzner console for errors:
- https://console.hetzner.cloud/projects/*/servers

Wait 2-3 minutes for cloud-init to complete. Then retry:

```bash
# Check cloud-init status
ssh -i ~/.ssh/id_rsa root@SERVER_IP cloud-init status

# View logs
ssh -i ~/.ssh/id_rsa root@SERVER_IP tail -f /var/log/cloud-init-output.log
```

### "Tunnel not connecting"

**Tailscale:**
```bash
# Check Tailscale status on server
ssh -i ~/.ssh/id_rsa root@SERVER_IP tailscale status

# Restart Tailscale
ssh -i ~/.ssh/id_rsa root@SERVER_IP systemctl restart tailscale
```

**Cloudflare:**
```bash
# Check tunnel status
ssh -i ~/.ssh/id_rsa root@SERVER_IP systemctl status cloudflared
```

**ngrok:**
```bash
# Check ngrok process
ssh -i ~/.ssh/id_rsa root@SERVER_IP ps aux | grep ngrok
```

## Post-Installation Setup

### First Login to Ghost

1. **Wait for DNS**
   - If setting up custom domain, wait for DNS propagation (15-30 minutes)
   - Or access by IP temporarily

2. **Access Ghost Admin**
   ```
   https://GHOST_DOMAIN/ghost/
   ```

3. **Complete Setup**
   - Create admin account
   - Configure site title & description
   - Choose theme
   - Write first post

### Configure Email (Optional but Recommended)

Ghost can send emails for password resets, member signups, etc.

1. **SMTP Configuration**
   ```bash
   # SSH to server
   ssh -i ~/.ssh/id_rsa root@ghost-blog
   
   # Edit Ghost config
   sudo nano /etc/ghost/config.production.json
   ```

2. **Add SMTP**
   ```json
   {
     "mail": {
       "transport": "SMTP",
       "options": {
         "service": "SendGrid",
         "auth": {
           "user": "apikey",
           "pass": "SG.xxxxx"
         }
       }
     }
   }
   ```

3. **Popular SMTP Services**
   - SendGrid (free tier: 100/day)
   - Mailgun (free tier: 5000/month)
   - AWS SES
   - Gmail SMTP

### Setup Backups to S3 (Optional)

For automatic daily backups to Amazon S3:

```bash
export BACKUP_S3_BUCKET="your-bucket-name"
export BACKUP_S3_KEY="AKIA..."
export BACKUP_S3_SECRET="..."

ssh -i ~/.ssh/id_rsa root@ghost-blog <<'EOF'
  # Configure S3 backup script
  # Already runs daily via cron
  /opt/ghost/backup.sh
  
  # Check logs
  tail -f /var/log/ghost-backup.log
EOF
```

### Enable SSL Auto-Renewal

SSL certificate auto-renews automatically, but you can manually check:

```bash
ssh -i ~/.ssh/id_rsa root@ghost-blog
certbot renew --dry-run
```

---

## Performance Optimization

### CDN Integration (Optional)

For better performance globally, use a CDN:

**Cloudflare (Free):**
1. Add domain to Cloudflare
2. Point nameservers to Cloudflare
3. Enable caching in Cloudflare dashboard

**CloudFront (AWS):**
1. Create CloudFront distribution
2. Point domain CNAME to CloudFront
3. Configure cache behavior in CloudFront

### Database Optimization

After a while, optimize the PostgreSQL database:

```bash
ssh -i ~/.ssh/id_rsa root@ghost-blog
sudo -u postgres vacuumdb -d ghost_production
```

### Memory/RAM Upgrade

If running out of memory:

1. Stop Ghost
2. Upgrade Hetzner server type
3. Restart

Initial `cx21` (4GB) should handle 1000s of daily visitors.

---

## Next Steps

1. ✅ Deploy server (instructions above)
2. ✅ Configure Ghost blog
3. ✅ Set up custom domain
4. ✅ Configure email (optional)
5. ✅ Enable CDN (optional)
6. ✅ Set up backups
7. ✅ Enable custom theme (optional)
8. ✅ Configure members/subscriptions (optional)

---

## Support

For issues:

1. **Ghost Documentation**: https://ghost.org/docs/
2. **Hetzner Support**: https://support.hetzner.com/
3. **Tunnel Provider Support**: See links above
4. **Server Logs**: Check `/var/log/` on the VPS

