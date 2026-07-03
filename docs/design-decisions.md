# Design decisions

Why the stack looks the way it does. 

## Choices (decisions made during design)

### D1 — Packer golden AMIs (not ansible-pull, not a hybrid)

**Decision:** Ansible roles are baked into immutable AMIs by Packer; Terraform launches from
those AMIs; only per-instance wiring happens at boot via cloud-init.

**Why:** Immutable infrastructure gives fast, deterministic scale-out (no config drift, no
boot-time dependency on a git server or Galaxy), which matters for an Auto Scaling Group that
adds instances under load. It also keeps a clean seam: Ansible owns "what's in the image",
Terraform owns "how it's wired".

**Alternatives considered:** `ansible-pull` at boot (simpler, fully dynamic, but slow boots and
a runtime dependency on repo availability); push-based Ansible with dynamic inventory (awkward
against an ASG whose instances come and go). Rejected in favour of immutability.

### D2 — WireGuard VPN (not OpenVPN, not AWS Client VPN)

**Decision:** self-managed WireGuard on a small instance, configured by Ansible.

**Why:** smallest footprint (runs comfortably on `t4g.nano`), modern/fast, minimal config
surface, and cheap — it fits the "smallest resources" constraint. AWS Client VPN is managed but
costs ~$0.10/hr per association + per-connection charges, disproportionate for this workload.
OpenVPN works but is heavier to run and configure.

### D3 — Full dev/staging/prod with `_envcommon` DRY

**Decision:** three environments (dev/staging/prod); component definitions live once in
`infrastructure/_envcommon/*.hcl` and are included by thin per-env units.

**Why:** demonstrates environment promotion and DRY as required (G7). Per-env differences are
isolated to `env.hcl` (CIDRs, sizing, NAT/HA toggles, AMI IDs), so the same component definition
serves every environment and drift between environments is impossible by construction.

### D4 — GitHub Actions + OIDC + GitOps promotion

**Decision:** GitHub Actions with per-environment OIDC roles (no static keys); feature branches
deploy to dev, `main` promotes to staging, prod is manual with multi-party approval.

**Why:** OIDC removes long-lived credentials from CI entirely. The branch/promotion model means
a change is exercised in dev before it can reach staging, and production is never touched without
explicit human sign-off from management, security and project management (enforced by GitHub
Environment protection rules). See runbook.md → GitOps deployment flow.

### D5 — Smallest-resource defaults, with prod overrides

**Decision:** Graviton `t4g` instances, Aurora Serverless v2 (0.5 ACU floor), a single NAT
gateway and a single DB instance by default; prod flips `single_nat_gateway=false` and
`aurora_add_reader=true`.

**Why:** honours "smallest possible resources" (G5) for day-to-day/dev cost while keeping the
HA levers one boolean away for production. Every such trade-off is a variable, not a hard-code.

### D6 — Self-signed ACM certificate for the lab

**Decision:** generate + import a self-signed cert into ACM so the public ALB can terminate
HTTPS without owning a domain; real environments pass `acm_certificate_arn`.

**Why:** lets us demonstrate encryption-in-transit end to end without registering DNS. The
switch to a real DNS-validated certificate is a single input.

### D7 — VPN as a single instance (not an ASG)

**Decision:** the WireGuard server is a standalone instance with an EIP and
`source_dest_check=false`.

**Why:** a routing VPN gateway must disable source/dest checking and hold a stable EIP — both
awkward to express through an ASG launch template. Correctness was prioritised over self-healing;
the production upgrade path (ASG + lifecycle hook to attach the EIP) is noted in architecture.md.

### D8 — One IaC security scanner: checkov

**Decision:** checkov is the single IaC security scanner.

**Why:** one actively-maintained scanner with broad Terraform policy coverage keeps the gate fast
and unambiguous. (tfsec is deprecated — folded into Trivy — and overlaps checkov, so a second
scanner adds noise, not coverage.)

### D9 — Testing posture: offline gate + dev

**Decision:** testing is the offline gate (fmt/validate/tflint/checkov/ansible-lint +
`packer validate`); real behaviour is validated by applying to **dev**. There is no local cloud
simulation.

**Why:** the gate catches formatting, correctness and policy issues in seconds with no cloud, and a
real `dev` apply is the honest test of runtime behaviour. Heavier layers (container role tests,
mocked module tests, local AWS emulation) are out of scope for this baseline — see STRUCTURE.md §11
for what those would add.

### D10 — Shift the gate left onto the workstation (CI as backstop)

**Decision:** the entire quality/security gate is defined once in `.pre-commit-config.yaml` and
runs as git hooks on the developer's machine. CI (`lint.yml`) only re-runs the *same* hooks via
`pre-commit run --all-files`. Hooks are split into a fast **pre-commit** stage (formatters, run on
every commit against changed files) and a heavier **pre-push** stage (validate, tflint, checkov,
ansible-lint, packer validate, run once before push). `make setup` installs the hooks; `make check`
reproduces CI exactly.

**Why:**
- **Feedback latency.** A formatting or policy failure is caught in seconds on the workstation
  instead of after a push→queue→runner→clone→install round-trip (minutes). Failures are found
  before they ever reach the shared pipeline.
- **Uses local compute.** Developer machines are idle most of the time and are typically faster
  than a shared runner; running the checks there costs nothing and parallelises across the team.
- **No local/CI drift.** Both sides execute the identical hook definitions, so "passes locally"
  genuinely means "passes CI." There is no second, hand-maintained list of checks in YAML to fall
  out of sync.
- **Cheaper, faster CI.** The runner reuses cached hook environments and does no bespoke work, so
  the pipeline is a short confirmation rather than the place the team waits.
- **Commits stay fast.** The commit/pre-push split means routine commits only pay for formatters;
  the expensive scans run once at push time, not on every commit.

**Trade-off:** contributors must run `make setup` once, and the checks require the underlying tools
(terraform/terragrunt/tflint/packer/python) locally — already listed as prerequisites. Hooks can be
bypassed with `--no-verify`, which is exactly why CI still re-runs them as a backstop.

### D11 — Modules referenced by local path

**Decision:** `_envcommon` points every component at `${get_repo_root()}/modules/<x>` — a local
path within this monorepo. Modules are **not** published or pinned by version tag yet.

**Why:** in a single-repo, single-team baseline, local paths are the simplest correct choice — a
commit pins the module code *and* every environment that consumes it **atomically**, so there is no
version-skew to reason about and no registry to run. Versioning modules (git tags or a private
Terraform Registry) buys you: independent promotion (dev can take a module change before
staging/prod), an auditable per-module changelog, and reuse across other repos. None of those apply
to this baseline.

**When to version, and how:** the moment a second repo/team consumes these modules, or you want an
environment to pin an *older* module while another moves ahead, split `modules/` into its own repo
(or publish to a registry) and change the `source` in each `_envcommon/*.hcl` to a pinned ref, e.g.
`git::git@github.com:org/infra-modules.git//network?ref=v1.4.0`. Because every source lives in
`_envcommon` (one place per component), this is a handful of one-line edits, and each `env.hcl` can
then track a different version. This mirrors the tag-pinned pattern used in production Terragrunt
estates. Until then, versioning is deliberately deferred to avoid the overhead.

### D12 — Cost-optimized by default, with prod overrides

**Decision:** every environment defaults to the cheapest safe configuration; `prod/env.hcl` opts
into the costlier, more resilient settings. Concretely:

| Lever | Non-prod | Prod | Why |
|-------|----------|------|-----|
| Aurora `min_capacity` | **0** (scale-to-zero / auto-pause) | 0.5 (always warm) | idle dev DBs cost ~nothing; prod avoids cold-start latency |
| NAT gateways | 1 shared | 1 per AZ | one NAT is the cheapest egress; prod needs AZ resilience |
| Instance detailed monitoring | off (free 5-min metrics) | on (1-min) | ~$2/instance/mo saved where fine-grained metrics aren't needed |
| Instance type | `t4g.micro`/`nano` | `t4g.small` | Graviton is the cheapest family; size up only in prod |
| Aurora reader | none | 1 in a 2nd AZ | HA only where it's paid for |

Also global (all envs): **Graviton (`t4g`)** instances, **gp3** volumes (cheaper/faster than gp2),
**8 GiB** roots, and **Serverless v2** so the DB bills per-second on actual load.

**Deliberately not done (documented trade-offs):**
- **NAT gateway → NAT instance.** A `fck-nat`-style `t4g.nano` NAT instance is ~$3/mo vs ~$32/mo for
  a managed NAT gateway — the single biggest lever for an idle lab. Left out to avoid managing
  another instance/AMI and the routing wiring; noted as the first optimization to reach for if the
  standing cost of dev matters. (See "Future considerations".)
- **VPC interface endpoints** (SSM/Secrets/etc.) to cut NAT *data-processing* charges: at lab
  traffic levels the ~$7/mo-per-endpoint cost **exceeds** what they'd save, so a single NAT is
  cheaper here. They pay off only at higher, sustained egress.

**Result:** an idle dev environment's standing cost is dominated by the one NAT gateway and the two
ALBs; the database, instances (at min size) and monitoring are near-minimal. `terragrunt run-all
destroy` remains the surest way to drop cost to zero between sessions.

### D13 — State locking via native S3 lockfile (no DynamoDB)

**Decision:** the S3 backend uses `use_lockfile = true` for state locking; there is no DynamoDB lock
table. This sets the Terraform floor to **`>= 1.10`**.

**Why:** since Terraform 1.10, the S3 backend locks state with a `.tflock` object using S3
conditional writes, making the separate DynamoDB table redundant. Dropping it removes a resource
(and its IAM/tagging/cost) per environment for zero loss of safety. The trade-off is the raised
minimum version (1.10 vs the older 1.2.9 baseline); every current Terraform release is well past
that, so it costs nothing in practice.
