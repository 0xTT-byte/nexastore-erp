# NexaStore ERP Infrastructure

Production-grade ERPNext deployment for a simulated Egyptian SME (electronics
retailer, 3 branches, 25 employees). Built to demonstrate Infrastructure
Engineering practices: hardening, RBAC, observability, and automated backups.

## Architecture

[Nginx TLS] → [ERPNext/Gunicorn] → [MariaDB] [Redis ×2]
                                          ↕
                                   [MinIO Backups]
                                          ↕
                              [Prometheus → Grafana]

## Infrastructure Stack
- **Reverse proxy:** Nginx with TLS 1.2/1.3, HSTS, rate limiting
- **App:** Frappe/ERPNext on Docker Compose
- **Database:** MariaDB (hardened, minimal privileges)
- **Cache/Queue:** Redis (authenticated)
- **Backups:** Automated to MinIO (S3-compatible), daily via cron
- **Monitoring:** Prometheus + Grafana (MariaDB + Redis exporters)

## Security Controls
| Control | Implementation |
|---------|---------------|
| TLS termination | Nginx, TLSv1.2/1.3 only |
| Login rate limiting | 5 req/min, 429 after burst |
| Security headers | HSTS, X-Frame-Options, X-Content-Type-Options |
| RBAC | 4 roles, module-level access restriction, tested |
| No standing admin | Named admin user, default Administrator disabled |
| DB hardening | Anonymous users removed, remote root disabled |
| Container isolation | Separate networks for frontend/backend/monitoring |

## RBAC Matrix
| Role | Accounts | Stock | Selling | HR | Create | Submit | Delete |
|------|----------|-------|---------|-----|--------|--------|--------|
| Accounts Manager | ✓ | ✓ | ✓ | ✗ | ✓ | ✓ | ✗ |
| Stock Manager | ✗ | ✓ | ✗ | ✗ | ✓ | ✓ | ✗ |
| Sales Manager | ✗ | ✗ | ✓ | ✗ | ✓ | ✓ | ✗ |
| Auditor | ✓ | ✓ | ✓ | ✓ | ✗ | ✗ | ✗ |

## Business Data
- 10 inventory items across 3 product categories
- 3 warehouses (Cairo, Alexandria, Mansoura)
- 3 suppliers, 5 customers
- Active stock, sales invoices, and purchase invoices
- Balance Sheet and P&L populated with real transactions

## Backup Strategy
- **Schedule:** Daily at 02:00 via cron
- **Target:** MinIO S3-compatible bucket (`frappe-backups`)
- **Contents:** DB dump + private files + public files
- **Retention:** 30 days

## Monitoring
- MariaDB: query rate, connections, slow queries (Grafana dashboard #7362)
- Redis: memory usage, hit rate, connected clients (Grafana dashboard #763)
- Alerts: MariaDB down, Redis memory >85%, disk <15%

## Quick Start
```bash
git clone <repo>
cp .env.example .env   # fill in passwords
docker compose up -d
./mgmt.sh status
```

## Setup Details
- **Frontend URL:** `https://erp.nexastore.local` (mapped to 127.0.0.1)
- **Monitoring:** `http://localhost:3000` (admin/admin123)
- **Backups:** `http://localhost:9001` (minioadmin/minioadmin123)
