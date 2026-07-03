# Runbook

## The offline gate (no cloud, no credentials)

The quality/security gate is defined once in `.pre-commit-config.yaml` and installed as git
hooks, so it runs automatically (fast formatters on commit, heavier checks on push). CI re-runs
the identical hooks as a backstop — see design-decisions.md → D10.

```bash
make setup     # one-time: install the git hooks
make check     # run the FULL gate now (same as CI): fmt, validate, tflint,
               # checkov, ansible-lint, packer validate
make fmt       # auto-fix formatting
```

Under the hood `make check` is just `pre-commit run --all-files` (both stages). Commits run only
the fast formatters; `git push` runs the heavier validate/lint/security/packer checks — all before
anything reaches CI.

There is no local AWS simulation. Beyond the offline gate, infrastructure is exercised by
applying to the **dev** environment (below).

## Real deployment (personal AWS account only — never company)

> One-time: create the OIDC IAM role for CI and (for real runs) ensure your CLI profile
> can reach eu-central-1. State buckets are auto-created by Terragrunt; edit the
> `state_bucket` suffix in each `infrastructure/<env>/env.hcl` to something globally unique.

```bash
export AWS_PROFILE=my-personal-account

# 1. Bake the golden AMIs
packer init packer/
packer build -only='amazon-ebs.*' packer/        # writes manifest.json

# 2. Wire the AMI IDs into the environment (from manifest.json), e.g.:
#    infrastructure/dev/env.hcl -> nginx_ami_id / node_ami_id / vpn_ami_id
#    (or read them via data.aws_ssm_parameter once CI has published them to SSM)

# 3. Deploy an environment (respects the dependency graph)
cd infrastructure/dev
terragrunt run-all apply --terragrunt-non-interactive

# 4. Tear down when done to stop charges
terragrunt run-all destroy --terragrunt-non-interactive
```

Rough cost while running: 1 NAT GW + 4× t4g.micro + 2 ALB + Aurora 0.5 ACU — a few USD/day.
Destroy when idle.

## VPN onboarding (WireGuard)

1. Read the server public key and endpoint:
   ```bash
   aws ssm get-parameter --name /test-aws-scenario/dev/wireguard/server_public_key --query Parameter.Value --output text
   terragrunt output -raw public_ip   # in infrastructure/dev/vpn
   ```
2. On your laptop, generate a keypair (`wg genkey | tee priv | wg pubkey`).
3. Append your `[Peer]` (client public key + an AllowedIPs `/32` in `10.8.0.0/24`) to the
   server's `/etc/wireguard/wg0.conf` (via SSM Session Manager), then `wg syncconf`.
4. Point your client `Endpoint` at the VPN EIP:51820 and set `AllowedIPs` to the VPC CIDR
   (e.g. `10.10.0.0/16`) to reach private hosts and Aurora.

## GitOps deployment flow

The pipeline (`.github/workflows/terraform.yml`) implements promotion by environment:

| Stage | Trigger | Gate |
|-------|---------|------|
| **plan** | any PR | none (read-only, plan posted for review) |
| **dev** | push to a `feature/**` or `JIRA-**` branch | auto (validated in dev before merge) |
| **staging** | push to `main` (i.e. after the dev-validated change merges) | `staging` environment protection |
| **prod** | manual `workflow_dispatch` only | `prod` environment: required approvals from **management + security + project management** |

- Feature branches deploy to **dev** so changes are validated in a real environment before merge.
- Merging to `main` promotes to **staging** — only changes that already ran in dev reach it.
- **prod** never deploys automatically: it is requested explicitly and blocked until the three
  required reviewers approve (configured as reviewers on the `prod` GitHub Environment).
- AWS auth is per-environment via **GitHub OIDC** (`AWS_ROLE_ARN` as an Environment secret); no
  long-lived keys.
- Changes under `ansible/` or `packer/` trigger `packer-ami` (validate on PR; build + publish AMI
  IDs to SSM on `main`).

### Repository setup required (once)

1. Create GitHub Environments `dev`, `staging`, `prod`.
2. On `staging`: optionally add a required reviewer. On `prod`: add the three required reviewers
   (management, security, project management) and, if desired, restrict to the `main` branch.
3. Add an Environment secret `AWS_ROLE_ARN` to each, pointing at that environment's OIDC role.
4. Feature branches must be named `feature/...` or `JIRA-...` (e.g. `JIRA-1234-add-cache`) to
   trigger a dev deploy.

## Common operations

| Task | Command (from `infrastructure/<env>`) |
|------|----------------------------------------|
| Plan one component | `cd network && terragrunt plan` |
| Apply one component | `cd aurora && terragrunt apply` |
| Roll instances to a new AMI | bump `*_ami_id` in `env.hcl`, `apply` the asg unit (ASG instance refresh handles the roll) |
| Rotate DB password | in Secrets Manager (RDS-managed secret); instances re-read on next boot |
| Shell into an instance | `aws ssm start-session --target <instance-id>` |
