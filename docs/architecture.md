# Architecture

## Overview

A 3-tier web application in **eu-central-1**, deployed per environment (dev/staging/prod).
All compute and data live in private subnets; the only inbound paths are the public ALB
(web traffic) and the WireGuard VPN (admin + database access).

```
                                   Internet
                                      │ 80 → 443
                        ┌─────────────▼──────────────┐  public subnets (3 AZ)
                        │  Public ALB (HTTPS)         │
                        └─────────────┬──────────────┘
                                      │ 80
                        ┌─────────────▼──────────────┐  web subnets (3 AZ)
                        │  nginx ASG (2–5)  AL2023    │
                        └─────────────┬──────────────┘
                                      │ 80
                        ┌─────────────▼──────────────┐  app subnets (3 AZ)
                        │  Internal ALB (HTTP)        │
                        └─────────────┬──────────────┘
                                      │ 3000
   WireGuard VPN  ─────────────▶ ┌────▼──────────────┐  app subnets (3 AZ)
   (public subnet, EIP)          │  Node.js ASG (2–5) │
        │  admin + 5432          └────┬──────────────┘
        │                             │ 5432
        │                    ┌────────▼──────────────┐  data subnets (3 AZ)
        └───────────────────▶│  Aurora PostgreSQL     │
                             │  Serverless v2         │
                             └───────────────────────┘
```

## Network segmentation

| Tier | Subnets | Contents | Internet |
|------|---------|----------|----------|
| public | 3 (`/24`) | Public ALB, NAT GW, VPN | inbound 80/443 + UDP 51820 |
| web | 3 (`/24`) | nginx ASG | none (egress via NAT) |
| app | 3 (`/24`) | Internal ALB, Node.js ASG | none (egress via NAT) |
| data | 3 (`/24`) | Aurora | none |

CIDR: each env uses a distinct `/16` (`dev 10.10`, `staging 10.20`, `prod 10.30`).
Subnets are carved as `/24`s at tier offsets (public 0, web 16, app 32, data 48) leaving room to grow.

## Security groups (least privilege, SG-to-SG)

```
alb_public   ── in 80/443 (0.0.0.0/0) ── egress 80 ─▶ web
web          ── in 80 ◀ alb_public, 80+ICMP ◀ vpn ── egress 80 ─▶ alb_internal, 443 ─▶ 0.0.0.0/0
alb_internal ── in 80 ◀ web ── egress 3000 ─▶ app
app          ── in 3000 ◀ alb_internal, 3000+ICMP ◀ vpn ── egress 5432 ─▶ data, 443 ─▶ 0.0.0.0/0
data         ── in 5432 ◀ app, 5432 ◀ vpn ── (no egress)
vpn          ── in UDP 51820 ◀ allowed CIDRs ── egress to VPC + 443 ─▶ 0.0.0.0/0
```

The only CIDR-based ingress rules are the public ALB (80/443) and the WireGuard UDP port;
everything else references another security group.

## Security posture

- **Private-only compute & DB.** No public IPs on instances; egress via a NAT gateway.
- **No SSH.** Shell access is via SSM Session Manager; network access to private hosts and
  the DB is via WireGuard. Instances carry `AmazonSSMManagedInstanceCore` only.
- **IMDSv2 required** on every launch template and the VPN instance.
- **Encryption at rest**: EBS volumes (gp3) and Aurora are KMS-encrypted (Aurora uses a CMK
  with rotation).
- **Encryption in transit**: public ALB terminates HTTPS (ACM cert; self-signed for the lab);
  Aurora enforces TLS via `rds.force_ssl=1`.
- **Secrets**: Aurora master credentials are managed by RDS in Secrets Manager; the app role
  is granted read on exactly that secret ARN.
- **State**: S3 (versioned, SSE, public access blocked) with native lockfile locking.
- **Observability**: VPC Flow Logs → CloudWatch; ALB access logs → S3 (when a bucket is set).
- **CI**: GitHub OIDC (no static keys); `checkov`/`tflint` gate every PR.

## Configuration management (Ansible + Packer)

Ansible roles (`common`, `nginx`, `nodejs`, `wireguard`) are baked into **golden AMIs** by
Packer (immutable infrastructure). Terraform launches instances from those AMIs; only the
runtime-specific wiring is done at boot via cloud-init user_data:

- **nginx**: writes `/etc/nginx/conf.d/00-upstream.conf` pointing at the internal ALB DNS.
- **node**: pulls DB credentials from Secrets Manager into `/etc/app/app.env`.
- **wireguard**: generates a per-instance server keypair and publishes the public key to SSM.

`common` applies baseline hardening (security patching via dnf-automatic, sysctl, sshd
lockdown, time sync) to every image.

## Trade-offs (documented)

- **Single NAT gateway** in dev/staging (cost) vs one-per-AZ in prod (`single_nat_gateway`).
- **Aurora single instance** by default (cost) vs a reader in a second AZ in prod (`aurora_add_reader`).
- **VPN as a single instance** (with EIP + `source_dest_check=false`) rather than an ASG —
  correctness (routing/EIP) over self-healing. For production, wrap it in an ASG + lifecycle hook.
- **Self-signed ACM cert** for the lab; swap for a DNS-validated cert (`acm_certificate_arn`) with a real domain.
