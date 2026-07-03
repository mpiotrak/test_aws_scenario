# test_aws_scenario

A practice-grade, security-first **3-tier AWS environment** provisioned with
**Terraform + Terragrunt** and configured with **Ansible + Packer** (golden AMIs).
Region: **eu-central-1 (Frankfurt)**. Designed to be applied cheaply and torn down fast.


## Topology

```
                          Internet
                             │  443/80
                    ┌────────▼─────────┐
                    │  Public ALB      │  (public subnets)
                    └────────┬─────────┘
                             │ 80
                    ┌────────▼─────────┐
                    │  nginx ASG       │  AL2023, min2/max5   (web subnets)
                    │  reverse proxy   │
                    └────────┬─────────┘
                             │ 80
                    ┌────────▼─────────┐
                    │  Internal ALB    │  (app subnets)
                    └────────┬─────────┘
                             │ 3000
                    ┌────────▼─────────┐
   WireGuard VPN ──▶│  Node.js ASG     │  AL2023, min2/max5   (app subnets)
   (admin + DB)     └────────┬─────────┘
        │                    │ 5432
        │           ┌────────▼─────────┐
        └──────────▶│  Aurora Postgres │  Serverless v2, 3 AZ  (data subnets)
                    │  (private only)  │
                    └──────────────────┘
```

See [`docs/architecture.md`](docs/architecture.md) for the full design,
[`docs/design-decisions.md`](docs/design-decisions.md) for *why* each choice was made,
[`docs/STRUCTURE.md`](docs/STRUCTURE.md) for a file-by-file walkthrough, and
[`docs/runbook.md`](docs/runbook.md) for operational procedures.

## Layout

| Path | What |
|------|------|
| `modules/` | Reusable, provider-pinned Terraform modules (network, security-groups, alb, asg, aurora, vpn, acm-selfsigned) |
| `infrastructure/` | Terragrunt DRY configs. Root `terragrunt.hcl` + `_envcommon/` shared inputs + `dev/staging/prod` |
| `packer/` | Golden-AMI templates (AL2023 arm64) baked with the Ansible roles |
| `ansible/` | `common`/`nginx`/`nodejs`/`wireguard` roles that Packer applies |
| `.github/workflows/` | CI: lint/security gate, plan-on-PR/gated-apply, Packer build |

## Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| terraform | `>= 1.10` (tested 1.10.5) | native S3 state locking (no DynamoDB) |
| terragrunt | `>= 0.55` | DRY multi-env |
| ansible / ansible-lint | `>= 2.16` | config management |
| packer | `>= 1.10` | golden AMIs |
| tflint, checkov | latest | security/quality gates |
| aws CLI | v2 | only for real applies |

Install the missing ones on macOS:

```bash
brew install ansible ansible-lint packer tflint checkov pre-commit
make setup   # installs the git hooks
```

## Quick start (offline — no AWS)

```bash
# 1. One-time: install the git hooks (the gate then runs on every commit/push)
make setup

# 2. Run the full gate on demand — identical to what CI runs (zero cloud)
make check          # fmt, validate, tflint, checkov, ansible-lint, packer validate
```

The gate is defined once in `.pre-commit-config.yaml` and runs on your workstation before
push; CI just re-runs the same hooks as a backstop (see
[`docs/design-decisions.md`](docs/design-decisions.md) → D10).

## Deploy for real (personal account only)

```bash
export AWS_PROFILE=my-personal-account          # NEVER a company profile
packer build -only='amazon-ebs.*' packer/       # bakes nginx, node, vpn AMIs
cd infrastructure/dev && terragrunt run-all apply
# ... test ...
terragrunt run-all destroy                       # tear down to stop costs
```

## Security posture (highlights)

- All compute + DB in **private subnets**; single public ingress (ALB) + WireGuard for admin/DB.
- **No SSH** — access via SSM Session Manager; **IMDSv2 required**.
- **Encryption at rest** (KMS on EBS + RDS) and **in transit** (ALB HTTPS, RDS `force_ssl`).
- **Least-privilege** security groups (SG-to-SG references, no broad CIDRs).
- DB credentials in **Secrets Manager**; Terraform state **encrypted + locked** (S3 native lockfile).
- CI authenticates via **GitHub OIDC** (no long-lived AWS keys); `checkov` gates every PR.

## Testing

The offline gate (`make check`) validates formatting, module correctness, linting and
security policy without any cloud — run it locally and it also runs in CI. Actual
infrastructure is exercised by applying to **dev** (see [runbook](docs/runbook.md)); there is
no local AWS simulation.
