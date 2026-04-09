# Docker Compose Alternative Deployment

For a **simpler alternative** using Docker Compose (no Hetzner API scripting required), here's how to deploy Ghost with tunnel access:

## Option: Docker Compose Deployment

### Prerequisites

- Any VPS with Docker and Docker Compose installed
- SSH access (even if later restricted)
- Tunnel provider account (Tailscale, Cloudflare, etc.)

### Deployment Steps

1. **SSH into server**
   ```bash
   ssh root@your-vps-ip
   ```

2. **Install Docker**
   ```bash
   curl -fsSL https://get.docker.com -o get-docker.sh
   sh get-docker.sh
   ```

3. **Install Docker Compose**
   ```bash
   curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" \
     -o /usr/local/bin/docker-compose
   chmod +x /usr/local/bin/docker-compose
   ```

4. **Create docker-compose.yml**
   ```yaml
   version: '3.8'

   services:
     db:
       image: postgres:15-alpine
       environment:
         POSTGRES_DB: ghost
         POSTGRES_USER: ghost
         POSTGRES_PASSWORD: ${DB_PASSWORD:-changeme123}
       volumes:
         - postgres_data:/var/lib/postgresql/data
       restart: unless-stopped

     ghost:
       image: ghost:5-alpine
       depends_on:
         - db
       environment:
         database__client: postgres
         database__connection__host: db
         database__connection__user: ghost
         database__connection__password: ${DB_PASSWORD:-changeme123}
         database__connection__database: ghost
         url: https://${GHOST_DOMAIN}
         NODE_ENV: production
         MAILGUN_DOMAIN: ${MAILGUN_DOMAIN:-}
         MAILGUN_API_KEY: ${MAILGUN_API_KEY:-}
       volumes:
         - ghost_content:/var/lib/ghost/content
       ports:
         - "80:2368"
         - "443:2368"
       restart: unless-stopped

     nginx:
       image: nginx:alpine
       ports:
         - "80:80"
         - "443:443"
       volumes:
         - ./nginx.conf:/etc/nginx/nginx.conf:ro
         - ./certs:/etc/nginx/certs:ro
       depends_on:
         - ghost
       restart: unless-stopped

   volumes:
     postgres_data:
     ghost_content:
   ```

5. **Create .env file**
   ```bash
   cat > .env <<EOF
   GHOST_DOMAIN=blog.example.com
   DB_PASSWORD=$(openssl rand -base64 16)
   EOF
   ```

6. **Start services**
   ```bash
   docker-compose up -d
   ```

7. **Install SSL (Let's Encrypt)**
   ```bash
   docker run --rm -it \
     -v $(pwd)/certs:/etc/letsencrypt \
     -v $(pwd):/var/www/html \
     certbot/certbot certonly \
       --standalone \
       -d blog.example.com \
       --email admin@example.com \
       --agree-tos
   ```

### Benefits of Docker Compose Approach

✅ **Simpler setup** - No API scripting needed
✅ **Standard format** - Uses Docker Compose standard
✅ **Easy updates** - Pull new Ghost image versions
✅ **Portable** - Works on any Docker-capable VPS
✅ **Scalable** - Easy to add more services

### Drawbacks

❌ **Manual server setup** - No automatic provisioning
❌ **More manual work** - Need to configure firewall, etc. yourself
❌ **Less integrated** - Hetzner-specific features not available

## Comparison: Bare Metal vs Docker Compose

| Aspect | Our Script | Docker Compose |
|--------|-----------|-----------------|
| Deployment Time | 10-15 min | 5-10 min |
| Hetzner Integration | ✅ Full | ❌ Minimal |
| VPS Support | Hetzner | Any Docker VPS |
| Automation | ✅ Auto provisioning | ❌ Manual |
| Learning Curve | Moderate | Easier |
| Maintenance | Simpler | Similar |
| Cost | Same | Same |
| Updates | Automated | Manual |
| Scaling | Easy | Easier |

## Which Should I Use?

**Use our Hetzner script if:**
- ✅ Deploying on Hetzner
- ✅ Want full automation
- ✅ Want automatic backups and monitoring
- ✅ Want one-command complete setup
- ✅ Want automatic SSL renewal

**Use Docker Compose if:**
- ✅ Already have a VPS elsewhere
- ✅ Prefer traditional Docker workflow
- ✅ Want more control over each component
- ✅ Don't need Hetzner-specific features
- ✅ Familiar with Docker debugging

## Advanced: Hybrid Approach

You can also combine both:

1. **Use our script** to provision Hetzner server
2. **Modify the cloud-init** to use Docker Compose instead of direct installation
3. **Get best of both worlds** - automation + Docker portability

See `cloud-init.yml` in the deploy script for cloud-init template.
