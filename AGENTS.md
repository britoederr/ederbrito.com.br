# Agent guide — ederbrito.com.br

Short index for AI tools. Prefer this file over reading every README.

## Monorepo map

| Path | What it is | Deep docs |
|------|------------|-----------|
| `src/frontend/` | Next.js 16 portfolio (Once UI) | `src/frontend/README.md` |
| `src/backend/` | Ideas only — no runnable APIs yet | `*/idea.md` |
| `sre/frontend/` | App K8s manifests (Deployment, Service, VirtualService) | `sre/README.md` |
| `src/components/database/` | Flyway SQL and image for the portfolio schema | `sre/README.md` |
| `sre/database/` | CloudNativePG Cluster, StorageClass, Flyway Job | `sre/README.md` |
| `sre/common/terraform/k8s/` | OKE cluster + VCN (Terraform) | `sre/README.md` |
| `sre/common/terraform/dns/` | OCI DNS A records → Istio ingress LB | `sre/README.md` |
| `sre/common/kubernetes/` | Platform: Istio Gateway, cert-manager, observability | `sre/README.md` |
| `sre/dashboards/` | Grafana JSON (manual import; do not load into context) | `sre/README.md` |
| `.github/workflows/` | CI: frontend deploy + OKE/platform bootstrap | — |

## Edit X → read Y

- Frontend UI/components → `src/frontend/AGENTS.md` + `.cursor/rules/frontend.mdc`
- Frontend content (blog/work bodies) → MDX under `src/frontend/src/app/`
- Portfolio records (person, about, pages) → `src/components/database/flyway/sql/` and `src/frontend/src/lib/portfolio.ts`
- Terraform / OCI → `.cursor/rules/sre-terraform.mdc` + `sre/README.md`
- K8s manifests / Istio / certs → `.cursor/rules/sre-k8s.mdc` + `sre/README.md`
- CI behavior → `.github/workflows/*.yml` (path filters matter)

## Hard constraints

- **Cloud:** OCI OKE Always Free (`sa-saopaulo-1`), not AWS EKS.
- **Nodes:** ARM64 `VM.Standard.A1.Flex` — images must be `linux/arm64` (or multi-arch).
- **CNI:** Cilium (exclusive), Hubble off. **Ingress:** Istio gateway + VirtualServices + Kiali. No Gateway API.
- **Image tags:** CI sets the frontend image via `kubectl set image` and substitutes the Flyway Job tag at apply time. Do not hardcode SHAs in manifests.
- **Secrets:** Never commit `.env`, `.tfvars`, OCI keys, Docker Hub tokens, or Postgres passwords. CI creates `flyway-credentials`, `portfolio-app-credentials`, `postgres-superuser`, and `portfolio-database-url` from GitHub secrets.
- **Postgres:** CloudNativePG in namespace `postgres`. Instance pods join the Istio mesh so Kiali can see port 5432. Port 8000 stays off the sidecar for the operator. Flyway does not join the mesh. StorageClass `postgres-retain` uses `vpusPerGB: "0"`. Do not add a WAL volume or backups (they spend the Always Free block allowance).

## Key commands

```bash
# Frontend
cd src/frontend && npm ci && npx tsc --noEmit && npx biome check . && npm run build

# Terraform (from module dir; needs OCI creds + backend)
cd sre/common/terraform/k8s && terraform init && terraform plan
cd sre/common/terraform/dns && terraform init && terraform plan
```

## Deploy ownership

1. Terraform applies OKE + DNS.
2. Platform workflow installs Cilium (CNI only), Istio, cert-manager, applies `sre/common/kubernetes/`.
3. Frontend workflow, on push to `main`: builds the frontend and Flyway images, installs CloudNativePG, applies `sre/database/`, waits for the cluster, runs the Flyway Job, then rolls out `sre/frontend/`.

PRs: `tsc`, Flyway migrate against ephemeral Postgres, and Trivy on both images. Push to `main` / tags: push the images, migrate, deploy.

## Token hygiene

Do not load `node_modules`, `.next`, lockfiles, `.terraform`, or large Grafana JSON into context. Use `.cursorignore`. Keep answers as patches, not README dumps.
