# Frontend agents

Next.js 16 + Once UI portfolio app.

- Conventions: `.cursor/rules/frontend.mdc` (and legacy notes below if needed).
- Human docs: `README.md` in this directory.
- Content: MDX pages. Portfolio records load from Postgres at request time (`src/lib/portfolio.ts`). Schema and seed live in `src/components/database/flyway/sql/`.
- Observability: OTEL → Jaeger; metrics at `/api/metrics`; Pino logs.
- Deploy: Docker multi-arch → OKE via `.github/workflows/frontend-deploy.yml`.

Routing is an Istio VirtualService under `sre/frontend/`. Do not add Gateway API HTTPRoutes.
