#!/bin/bash
#
# Cost Calculator & Estimator for Ghost on Hetzner
#

print_cost_table() {
    cat <<'EOF'

╔══════════════════════════════════════════════════════════════════════════════╗
║                    GHOST ON HETZNER - COST BREAKDOWN                        ║
╚══════════════════════════════════════════════════════════════════════════════╝

REQUIRED COSTS (Monthly USD)
────────────────────────────

═ HETZNER VPS SERVER ═

┌─────────────┬──────────────┬──────────┬────────────┬─────────────┐
│ Plan        │ CPU  │ RAM  │ Storage  │ EUR/Month  │ USD/Month*  │
├─────────────┼──────┼──────┼──────────┼────────────┼─────────────┤
│ CX11        │ 1    │ 1GB  │ 25GB SSD │ €2.49      │ $2.73       │
│ CX21        │ 2    │ 4GB  │ 40GB SSD │ €5.83      │ $6.41       │
│ CX31        │ 2    │ 8GB  │ 80GB SSD │ €11.66     │ $12.81      │
│ CX41        │ 4    │ 16GB │ 160GB    │ €20.90     │ $22.99      │
└─────────────┴──────┴──────┴──────────┴────────────┴─────────────┘

RECOMMENDATION: CX21 ($6.41/month) - handles most use cases
   - Up to 10,000 monthly visitors
   - Standard blog with media
   - Good performance
   - Plenty of room to grow

═ TUNNEL PROVIDER ACCESS ═

┌────────────────┬──────────────┬────────────────────────────────┐
│ Provider       │ Price        │ Best For                       │
├────────────────┼──────────────┼────────────────────────────────┤
│ Tailscale      │ Free - $10   │ Easiest, most secure, freemium │
│ Cloudflare     │ Free         │ If already using Cloudflare    │
│ ngrok          │ Free - $15   │ Quick testing, limited tier    │
│ WireGuard      │ Free         │ Self-hosted, no account needed │
└────────────────┴──────────────┴────────────────────────────────┘

FREE = No additional cost for tunnel access


OPTIONAL COSTS
──────────────

═ DOMAIN NAME ═

Top-level domains (first year):
   .com: $8-15
   .blog: $12-25
   .io: $35-50
   
Annual renewal typically same price
Registrars: Namecheap, GoDaddy, Bluehost, etc.


═ S3 BACKUPS (Amazon AWS) ═

Standard storage: $0.023 per GB/month
Backup scenario (conservative):
   Daily backup: 500MB
   Retention: 30 backups
   Cost: $0.023 × 15GB ≈ $0.35/month

If 5 years of backups:
   $0.023 × 90GB ≈ $2.07/month

Most cost: $0-5/month (negligible)


═ EMAIL SERVICE (for notifications) ═

SendGrid:
   100 emails/day FREE tier
   $14.95/month for 10,000/month

Mailgun:
   5,000 emails/month FREE
   $0.50 per 1,000 over 5,000

Usually not needed; Blog rarely emails


═ CDN (optional, for global speed) ═

Cloudflare:
   FREE plan - All you need for blogs
   Pro: $20/month (business features)
   Business: $200/month

Recommended: Stay on FREE plan


═ MONITORING & ANALYTICS ═

New Relic: Free tier (perfect for small blogs)
Google Analytics: Free (built into Ghost)
Sentry: Free tier ($0-400/month for paid)

Usually: $0 (free tiers sufficient)


TOTAL MONTHLY COSTS
───────────────────

╔════════════════════════════════════════════════════════╗
║              BARE MINIMUM SETUP                        ║
║ ────────────────────────────────────────────────────  ║
║  Hetzner CX21 VPS:              $6.41                 ║
║  Tunnel Provider:                $0 (Free tier)       ║
║  Backups (local):                $0                   ║
║  SSL Certificate:                $0 (Let's Encrypt)   ║
║                                  ──────               ║
║  TOTAL PER MONTH:     $6.41 ~ $7/month               ║
║  TOTAL PER YEAR:      ~$85/year                       ║
╚════════════════════════════════════════════════════════╝

╔════════════════════════════════════════════════════════╗
║              RECOMMENDED SETUP                         ║
║ ────────────────────────────────────────────────────  ║
║  Hetzner CX21 VPS:              $6.41                 ║
║  Tunnel (Tailscale Premium):    $5/month              ║
║  S3 Backups:                    $2/month              ║
║  Domain name (amortized):       $1.50/month           ║
║  Email service (optional):      $0                    ║
║  Monitoring (free):             $0                    ║
║                                  ──────               ║
║  TOTAL PER MONTH:     $14.91 ~ $15/month             ║
║  TOTAL PER YEAR:      ~$180/year                      ║
╚════════════════════════════════════════════════════════╝

╔════════════════════════════════════════════════════════╗
║              BUSINESS SETUP                           ║
║ ────────────────────────────────────────────────────  ║
║  Hetzner CX31 VPS (8GB):        $12.81                ║
║  Tunnel (Tailscale Premium):    $10/month             ║
║  S3 Backups (daily):            $5/month              ║
║  Domain name (premium):         $3/month              ║
║  Email service (SendGrid):      $20/month             ║
║  CDN (Cloudflare Pro):          $20/month             ║
║  Monitoring (New Relic Pro):    $50/month             ║
║  Automated uptime checks:       $10/month             ║
║                                  ──────               ║
║  TOTAL PER MONTH:     ~$131/month                     ║
║  TOTAL PER YEAR:      ~$1,570/year                    ║
╚════════════════════════════════════════════════════════╝


COST COMPARISON - Ghost vs Other Platforms
────────────────────────────────────────────

├─────────────────────┬──────────────┬────────────────────┤
│ Platform            │ Monthly Cost │ Notes              │
├─────────────────────┼──────────────┼────────────────────┤
│ Ghost on Hetzner    │ $7-15        │ Full control       │
│ Ghost Pro (hosted)  │ $29-299      │ Managed, updates   │
│ Medium              │ $0-168       │ Limited features   │
│ Substack            │ $0           │ No monetization    │
│ Wix                 │ $5-45        │ Website builder    │
│ Squarespace         │ $12-33       │ Beautiful templates│
│ WordPress.com       │ $4-45        │ Good features      │
├─────────────────────┼──────────────┼────────────────────┤
│ WINNER: Ghost       │ LOWEST COST  │ Lowest + Full OSS  │
└─────────────────────┴──────────────┴────────────────────┘


ROI & PAYBACK PERIOD
────────────────────

Starting blog (at $7/month = $84/year):

Break-even scenarios:
   • 100 paid members at $5/month  →  Profitable immediately
   • Sponsored posts ($500/month)  →  Breaks even in 1 day
   • AdSense ($100/month)          →  Breaks even in 1 month
   • Affiliate sales ($200/month)  →  Breaks even in 1 week

Self-hosted blog typically earns back costs in 1-3 months.


SCALING COSTS
─────────────

Traffic doesn't significantly increase costs ON THIS VPS until:
   • 100,000+ monthly visitors
   • Multiple concurrent users (unlikely for blog)
   • Large media files (>1GB/month)

At that point: $6.41 → $12.81 (CX31) or $22.99 (CX41)
Still extremely affordable compared to managed platforms.


COST OPTIMIZATION TIPS
──────────────────────

1. Use free tier of everything (Tailscale, S3, Cloudflare)
   → Save $30-40/month

2. Use local backups instead of S3
   → Save $2-5/month

3. Register domain at new registrar (not premium)
   → Save $5-10/year

4. Use free email service (SendGrid free tier)
   → Save $14-20/month

5. Start with smaller VPS (CX11), upgrade if needed
   → Save $3-4/month initially

6. Never use paid CDN (Cloudflare free is enough)
   → Save $20/month


COST REDUCTION STRATEGIES
─────────────────────────

Scenario 1: Bootstrap startup (minimize cost)
   • CX11 VPS                      → $2.73/month
   • Free tunnel (WireGuard)       → $0
   • Local backups                 → $0
   • .tk domain (free)             → $0
   • SendGrid free (100/day)       → $0
   TOTAL: $2.73/month

Scenario 2: Side project (low cost)
   • CX21 VPS                      → $6.41/month
   • Tailscale free                → $0
   • S3 backups                    → $1/month
   • Budget domain (.site)         → $1/month
   TOTAL: $8.41/month

Scenario 3: Professional blog (recommended)
   • CX21 VPS                      → $6.41/month
   • Tailscale                     → $5/month
   • S3 backups                    → $2/month
   • Premium domain                → $1.50/month
   • SendGrid (if needed)          → $0 (free) or $14.95
   TOTAL: $14.91 - $29.86/month


WHEN TO UPGRADE
────────────────

Upgrade VPS from CX21 to CX31 when:
   ✓ Monthly visitors exceed 50,000
   ✓ Consistently high CPU usage (>80%)
   ✓ Website feels slow despite CDN
   ✓ Database grows beyond 10GB
   ✓ Multiple concurrent users (50+)

Upgrade tunnel from free to paid when:
   ✓ Multiple admins need access
   ✓ Enterprise security needed
   ✓ SLA/uptime guarantees required

Usually stays at CX21 + free tier indefinitely.


TOTAL COST OVER TIME
─────────────────────

Bare minimum setup ($7/month):
   Year 1:    $84 + initial domain $10 = $94
   Year 2:    $84
   Year 3:    $84
   Year 5:    $420 + 1 domain renewal $15 = $435
   Year 10:   $840 + 2 domain renewals $30 = $870

vs Self-hosted Ghost Pro ($299/month):
   Year 1:    $3,588
   Year 2:    $3,588
   Year 5:    $17,940
   Year 10:   $35,880

SAVINGS OVER 10 YEARS: ~$35,000!


FINAL COST SUMMARY
──────────────────

Cheapest: $3-7/month (self-hosted, no frills)
Recommended: $15-20/month (with backups, domain)
Business: $50-150/month (monitoring, CDN, email)
Never: >$300/month (Ghost Pro managed is cheaper if you want managed)

Most blogs run profitably at RECOMMENDED tier.

             ╔════════════════════════════════════╗
             ║  GHOST HETZNER = BEST VALUE        ║
             ║  Full control + lowest cost + free ║
             ╚════════════════════════════════════╝

* USD conversion varies (1 EUR ≈ $1.10)

EOF
}

# Check if running interactive or just displaying
if [[ "${1:-}" == "--info" ]] || [[ "${1:-}" == "--display" ]]; then
    print_cost_table
elif [[ -t 0 ]]; then
    print_cost_table
else
    # Allow sourcing this script
    print_cost_table
fi
