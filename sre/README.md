# Infrastructure — ederbrito.com.br

Terraform and Kubernetes configuration for running the portfolio on OCI's Always Free tier. Covers the OKE cluster, networking, DNS, Cilium CNI, Istio ingress, observability stack, and the frontend Kubernetes deployment.

## Table of Contents

- [Layout](#layout)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
- [Observability Stack](#observability-stack)
- [Frontend Deployment](#frontend-deployment)
- [CI/CD Pipeline](#cicd-pipeline)
- [Configuration Reference](#configuration-reference)
- [Making It 100% Free](#making-it-100-free)
- [Cost Breakdown](#cost-breakdown)
- [Cleanup](#cleanup)
- [Troubleshooting](#troubleshooting)
- [Important Notes](#important-notes)

## Layout

```
sre/
├── frontend/               # Kubernetes manifests for the Next.js app
│   ├── namespace.yaml
│   ├── deployment.yaml     # App deployment (image tag set by CI)
│   ├── service.yaml        # ClusterIP service on port 3000
│   └── virtualservice.yaml # Istio route for ederbrito.com.br
├── database/               # Shared Postgres (CloudNativePG) + Flyway Job
│   ├── namespace.yaml      # postgres; Flyway stays out of the mesh
│   ├── storageclass.yaml   # postgres-retain, 0 VPUs, Retain
│   ├── cluster.yaml        # 2 instances, 10Gi PVC each
│   └── flyway-job.yaml     # portfolio migrations (image tag set by CI)
├── dashboards/             # Grafana JSON, provisioned by the grafana-dashboards ConfigMap
│   ├── dashboard_cilium.json
│   ├── dashboard_k8s_global.json
│   ├── dashboard_k8s_namespace.json
│   ├── dashboard_k8s_nodes.json
│   ├── dashboard_k8s_pods.json
│   └── dashboard_logs.json
└── common/
    ├── terraform/
    │   ├── k8s/            # OKE cluster, VCN, subnets, node pool
    │   └── dns/            # OCI DNS zone and A records
    └── kubernetes/         # Platform + observability
        ├── namespace.yaml
        ├── ingressgateway.yaml
        ├── virtualservices.yaml
        ├── kiali.yaml
        ├── certificate.yaml
        ├── certissuer.yaml
        ├── prometheus.yaml
        ├── grafana.yaml
        ├── jaeger.yaml
        ├── loki.yaml
        ├── alloy.yaml
        ├── cadvisor.yaml
        └── node-exporter.yaml
```

## Architecture

### Cluster

- **Provider**: Oracle Cloud Infrastructure (OCI) — Always Free tier
- **Region**: São Paulo (`sa-saopaulo-1`)
- **Engine**: Oracle Kubernetes Engine (OKE), BASIC_CLUSTER type (free control plane)
- **Kubernetes**: `v1.37.1`
- **Nodes**: 2× `VM.Standard.A1.Flex` — ARM64, 2 OCPUs, 12GB RAM, 50GB boot volume each
- **CNI**: Cluster created with Flannel; CI replaces with exclusive **Cilium** (Hubble off)

> Changing CNI or jumping major Kubernetes versions on Always Free typically requires **cluster recreate**, then re-bootstrap of Cilium/cert-manager/manifests.

### Networking

| Subnet | CIDR | Type | Purpose |
|--------|------|------|---------|
| API Endpoint | 10.0.1.0/24 | Public | OKE control plane |
| Load Balancer | 10.0.2.0/24 | Public | Istio ingress LB |
| Worker Nodes | 10.0.3.0/24 | Private | Application workloads |

The worker node subnet has no inbound public route. Outbound internet access goes through a NAT Gateway. A Service Gateway allows private nodes to reach OCI services without public internet.

### CNI and ingress

Cilium owns pod networking (after Flannel removal) and kube-proxy replacement. Hubble and Cilium Gateway API are off. Istio ingress and Kiali are the edge. An OCI Load Balancer (10Mbps shape, free tier) fronts `istio-ingressgateway`.

### TLS

cert-manager 1.19 issues and renews certificates automatically via Let's Encrypt. HTTP-01 challenges use the Istio ingress class. The certificate Secret lives in `istio-system`.

## Prerequisites

| Tool | Version |
|------|---------|
| Terraform | >= 1.12.2 |
| OCI CLI | latest, configured |
| kubectl | >= 1.37.1 |
| Helm | >= 3.0 |

### OCI Account Setup

Before running Terraform you need:
- A **compartment OCID** where resources will be created
- An **Object Storage bucket** for Terraform state (10GB Always Free)
- An **SSH public key** for node access
- An **API key pair** for Terraform authentication

```bash
# 1. Sign up at oracle.com/cloud/free
# 2. Create API key: Identity → Users → Your User → API Keys
# 3. Create compartment: Identity → Compartments
# 4. Create bucket: Object Storage → Buckets → terraform-state
```

## Getting Started

### 1. Configure OCI credentials

```bash
# Option A: OCI CLI
oci setup config

# Option B: environment variables
export TF_VAR_compartment_ocid="ocid1.compartment.oc1..xxxxx"
export TF_VAR_ssh_public_key="$(cat ~/.ssh/id_rsa.pub)"
```

### 2. Provision the Kubernetes cluster

```bash
cd sre/common/terraform/k8s

terraform init \
  -backend-config="tenancy_ocid=$TF_VAR_tenancy_ocid" \
  -backend-config="bucket=terraform-state" \
  -backend-config="namespace=<your-namespace>" \
  -backend-config="key=ederbrito/common/oke" \
  -backend-config="user_ocid=$TF_VAR_user_ocid" \
  -backend-config="fingerprint=$TF_VAR_fingerprint" \
  -backend-config="private_key_path=oci_api_key.pem" \
  -backend-config="region=sa-saopaulo-1"

terraform plan
terraform apply   # ~15-20 minutes
```

### 3. Get kubeconfig

```bash
CLUSTER_OCID=$(terraform output -raw cluster_id)

oci ce cluster create-kubeconfig \
  --cluster-id $CLUSTER_OCID \
  --file ~/.kube/config \
  --region sa-saopaulo-1 \
  --token-version 2.0.0 \
  --kube-endpoint PUBLIC_ENDPOINT

kubectl get nodes
```

### 4. Install Cilium CNI, then Istio

```bash
helm repo add cilium https://helm.cilium.io/
helm repo add istio https://istio-release.storage.googleapis.com/charts
helm repo update

# Remove Flannel so Cilium owns CNI exclusively
kubectl -n kube-system delete daemonset kube-flannel-ds --ignore-not-found
kubectl -n kube-system delete configmap kube-flannel-cfg --ignore-not-found

helm upgrade --install cilium cilium/cilium \
  --namespace kube-system \
  --version 1.17.6 \
  --set operator.replicas=1 \
  --set ipam.mode=kubernetes \
  --set tunnelProtocol=vxlan \
  --set kubeProxyReplacement=true \
  --set gatewayAPI.enabled=false \
  --set hubble.enabled=false \
  --wait --timeout 15m

helm upgrade --install istio-base istio/base -n istio-system --create-namespace --version 1.30.8
helm upgrade --install istiod istio/istiod -n istio-system --wait --version 1.30.8
helm upgrade --install istio-ingressgateway istio/gateway --version 1.30.8 -n istio-system --wait \
  --set "service.annotations.service\.beta\.kubernetes\.io/oci-load-balancer-shape=10Mbps"

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm upgrade --install kube-state-metrics prometheus-community/kube-state-metrics \
  -n kube-system --version 9.1.0 --wait
```

### 5. Install cert-manager

```bash
helm repo add jetstack https://charts.jetstack.io --force-update
helm repo update

helm upgrade --install cert-manager jetstack/cert-manager \
  --namespace cert-manager \
  --create-namespace \
  --version v1.21.3 \
  --set crds.enabled=true \
  --wait
```

### 6. Deploy the platform / observability stack

```bash
find sre/common/kubernetes -name '*.yaml' ! -name 'grafana-dashboards.yaml' -print0 \
  | xargs -0 -n1 kubectl apply -f
kubectl apply --server-side --force-conflicts -f sre/common/kubernetes/grafana-dashboards.yaml
```

### 7. Configure DNS

DNS Terraform reads the Istio ingress LoadBalancer Service IP (`istio-ingressgateway` in `istio-system`).

```bash
cd sre/common/terraform/dns

terraform init \
  -backend-config="tenancy_ocid=$TF_VAR_tenancy_ocid" \
  -backend-config="bucket=terraform-state" \
  -backend-config="namespace=<your-namespace>" \
  -backend-config="key=ederbrito/common/dns" \
  -backend-config="user_ocid=$TF_VAR_user_ocid" \
  -backend-config="fingerprint=$TF_VAR_fingerprint" \
  -backend-config="private_key_path=oci_api_key.pem" \
  -backend-config="region=sa-saopaulo-1"

terraform plan
terraform apply
```

> To avoid the DNS zone cost, skip this step and use an external provider — see [Making It 100% Free](#making-it-100-free).

### 8. Deploy the frontend

```bash
kubectl apply -f sre/frontend/
```

See [Frontend Deployment](#frontend-deployment) for image pull secret setup and updating the image tag.

### 9. Verify

```bash
kubectl get nodes
kubectl get pods -n kube-system -l k8s-app=cilium
kubectl get pods -n observability
kubectl get pods -n cert-manager
kubectl get pods -n ederbrito
kubectl get gateway,virtualservice -A
kubectl get svc -n istio-system istio-ingressgateway   # check for external IP
```

## Observability Stack

Public UIs are reachable via HTTPS through the Cilium Gateway. Collectors (Alloy, cAdvisor, Node Exporter) stay in-cluster only.

| Tool | URL / exposure | Purpose |
|------|----------------|---------|
| Prometheus | `prometheus.ederbrito.com.br` | Metrics collection, alerting rules |
| Grafana | `grafana.ederbrito.com.br` | Dashboards (Kubernetes, app metrics, logs, traces) |
| Jaeger | `jaeger.ederbrito.com.br` | Distributed tracing (OTLP ingest) |
| Loki | `loki.ederbrito.com.br` | Log aggregation (**72h / 3-day** retention via compactor) |
| Alloy | (DaemonSet, in-cluster) | Pod logs + cluster events → Loki |
| cAdvisor | (DaemonSet, in-cluster) | Container / cgroup metrics → Prometheus |
| Node Exporter | (DaemonSet, in-cluster) | Host metrics (`node_*`) → Prometheus |
| Kiali | `kiali.ederbrito.com.br` | Istio service mesh UI |
| kube-state-metrics | (Helm in `kube-system`) | Object-state metrics (`kube_*`); installed by the platform workflow |

Observability workloads run in the `observability` namespace. Kiali and istiod run in `istio-system`. kube-state-metrics runs in `kube-system`.

### Metric sources

| Series prefix | Source | Notes |
|---------------|--------|-------|
| `container_*` / `machine_*` | kubelet cAdvisor proxy **and** standalone cAdvisor | Prometheus still scrapes `kubernetes-nodes-cadvisor`; DaemonSet adds a direct `/metrics` scrape via pod annotations |
| `node_*` | Node Exporter | Dedicated Prometheus job `node-exporter` (not annotation scrape) |
| `kube_*` | kube-state-metrics | Needed by Grafana node/pod dashboards (`kube_node_info`, `kube_pod_info`, …) |

Prometheus labels every scrape with `cluster: ederbrito` (scrape-time relabel; required by the Grafana JSON under `sre/dashboards/`). The `node-exporter` job also sets `instance` and `node` to the Kubernetes node name and overwrites `node_uname_info.nodename` to match — OKE nodes are often named by private IP while the kernel hostname differs, which would otherwise break the Nodes dashboard `instance` variable.

### Application scrape annotations

Prometheus discovers application pods via annotations. The frontend pod sets:

```yaml
prometheus.io/scrape: "true"
prometheus.io/port: "3000"
prometheus.io/path: "/api/metrics"
```

### Grafana datasources and dashboards

Grafana is provisioned with Prometheus, Loki, and Jaeger datasources (`sre/common/kubernetes/grafana.yaml`). The Jaeger UI is served at `https://jaeger.ederbrito.com.br/` (`http://tracing:80`).

Dashboard JSON in `sre/dashboards/` is loaded by Grafana from the `grafana-dashboards` ConfigMap (`sre/common/kubernetes/grafana-dashboards.yaml`). After editing a JSON file, regenerate and apply it with server-side apply (a normal apply stores a copy in an annotation and exceeds the size limit):

```bash
kubectl create configmap grafana-dashboards -n observability \
  --from-file=sre/dashboards --dry-run=client -o yaml \
  | kubectl apply --server-side --force-conflicts -f -
```

| File | Focus |
|------|--------|
| `dashboard_k8s_global.json` | Cluster-wide CPU/memory/network |
| `dashboard_k8s_nodes.json` | Per-node view (`node_*` + `kube_*`) |
| `dashboard_k8s_namespace.json` / `dashboard_k8s_pods.json` | Namespace / pod views |
| `dashboard_istio_service.json` | Istio service metrics |
| `dashboard_logs.json` | Loki log explorer |

### Logs pipeline

```
Pods / events  →  Alloy (DaemonSet)  →  Loki (72h retention)  →  Grafana
```

Apply collectors with the rest of the platform manifests:

```bash
find sre/common/kubernetes -name '*.yaml' ! -name 'grafana-dashboards.yaml' -print0 \
  | xargs -0 -n1 kubectl apply -f
kubectl apply --server-side --force-conflicts -f sre/common/kubernetes/grafana-dashboards.yaml
kubectl get pods -n observability
```

> Default credentials for each tool may need to be configured. Check the relevant manifest in `sre/common/kubernetes/`.

## Frontend Deployment

Manifests in `sre/frontend/` deploy the Next.js app into the `ederbrito` namespace.

**Create the image pull secret before applying:**

```bash
kubectl create secret docker-registry dockerhub-secret \
  --docker-username=<user> \
  --docker-password=<token> \
  -n ederbrito
```

**Apply manifests:**

```bash
kubectl apply -f sre/frontend/
```

**Update the image after a new build:**

```bash
kubectl set image deployment/frontend \
  frontend=docker.io/britoederr/ederbrito.com.br:<tag> \
  -n ederbrito
```

`virtualservice.yaml` routes `ederbrito.com.br` to `frontend.ederbrito.svc.cluster.local:3000` through the Istio gateway `ederbrito-com-br-gateway`.

The Deployment reads `DATABASE_URL` from the `portfolio-database-url` Secret in `ederbrito`. CI creates that Secret. Pages are rendered on each request; the image build does not connect to Postgres.

## Database

CloudNativePG chart `0.29.2` runs in `cnpg-system`. The cluster `postgres` in namespace `postgres` has 2 instances, streaming replication, and automatic failover. Each instance has a 10Gi volume on StorageClass `postgres-retain` (`vpusPerGB: "0"`, `reclaimPolicy: Retain`). There is no WAL volume and no backup, so the volumes stay inside the Always Free 200 GB block allowance.

Services (ClusterIP only). Instance pods run an Istio sidecar so Kiali shows queries on 5432 and replication between the two instances. Port 8000 is excluded for the CloudNativePG operator. The Flyway Job does not join the mesh.

| Service | Use |
|---------|-----|
| `postgres-primary.postgres.svc` | Primary. Flyway and the frontend. Port name `tcp-postgresql` so Kiali shows the service instead of PassthroughCluster |
| `postgres-replicas.postgres.svc` | Replicas. Read scaling |
| `postgres-rw.postgres.svc` | Operator-managed primary Service. Port name `postgresql`, which Istio classifies as passthrough |

Database `portfolio` is owned by `flyway`. `portfolio_app` has `SELECT` only. Later services get their own database and login on this cluster, not tables in `portfolio`.

Flyway SQL is in `src/components/database/flyway/sql/`. New content is a new versioned file (`V3__...sql`). Do not edit a migration that has already run.

GitHub secrets `FLYWAY_PASSWORD`, `PORTFOLIO_APP_PASSWORD`, and `POSTGRES_SUPERUSER_PASSWORD` are required before the first deploy. Use URL-safe passwords.

## CI/CD Pipeline

Two GitHub Actions workflows:

| Workflow | Role |
|----------|------|
| `terraform-oke.yml` | Terraform plan/apply OKE + DNS; bootstrap Cilium, Istio, cert-manager, platform manifests |
| `frontend-deploy.yml` | `tsc`, Flyway migrate, and Trivy on both images. On push: push images, CloudNativePG, cluster, Flyway Job, frontend rollout |

**Triggers**:
- Pull requests → Terraform validate/plan only (no apply); frontend typecheck, Flyway migrate, and Trivy on both images (no push)
- Push to `main` / tags (`v*.*.*`) → apply + deploy

Push deploy order: Helm-install CloudNativePG → apply the cluster and wait until Ready → wait for role `portfolio_app` → recreate the Flyway Job and wait until complete → roll out the frontend.

**Required GitHub Secrets**:

| Secret | Description |
|--------|-------------|
| `TF_VAR_TENANCY_OCID` | OCI tenancy OCID |
| `TF_VAR_USER_OCID` | OCI user OCID |
| `TF_VAR_FINGERPRINT` | API key fingerprint |
| `TF_VAR_PRIVATE_KEY` | OCI API private key (base64 encoded) |
| `TF_VAR_OCI_BUCKET_NAME` | Object Storage bucket for Terraform state |
| `TF_VAR_OCI_COMPARTMENT_ID` | OCI compartment OCID |
| `TF_VAR_SSH_PUBLIC_KEY` | SSH public key for node access |
| `DOCKERHUB_USERNAME` / `DOCKERHUB_TOKEN` | Frontend and Flyway image push/pull |
| `FLYWAY_PASSWORD` | Login `flyway` on database `portfolio` |
| `PORTFOLIO_APP_PASSWORD` | Login `portfolio_app` (SELECT only) |
| `POSTGRES_SUPERUSER_PASSWORD` | Postgres superuser |

The frontend pipeline builds a multi-arch image, pushes to `britoederr/ederbrito.com.br` on Docker Hub, and the Flyway image to `britoederr/ederbrito-flyway`. Migrations run before `kubectl set image` on the frontend.

## Configuration Reference

### Kubernetes module (`sre/common/terraform/k8s/`)

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `compartment_ocid` | Yes | — | OCI compartment OCID |
| `ssh_public_key` | Yes | — | SSH public key for node access |
| `project_name` | Yes | — | Resource name prefix |
| `kubernetes_version` | No | `v1.37.1` | Kubernetes version |
| `region` | Yes | — | OCI region |

### DNS module (`sre/common/terraform/dns/`)

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `compartment_ocid` | Yes | — | OCI compartment OCID |
| `domain_name` | Yes | — | Domain name |
| `dns_ttl` | No | `300` | DNS TTL in seconds |
| `region` | Yes | — | OCI region |

### Terraform state keys

| Module | State key |
|--------|-----------|
| Kubernetes | `ederbrito/common/oke` |
| DNS | `ederbrito/common/dns` |

The Object Storage bucket must exist before `terraform init`. Create it via OCI Console or CLI.

## Making It 100% Free

OCI DNS costs ~$0.50/month. To eliminate that, use an external DNS provider (Cloudflare free tier, Registro.br, etc.):

1. Get the load balancer IP after the Istio ingress gateway is ready:
   ```bash
   kubectl get svc -n istio-system istio-ingressgateway \
     -o jsonpath='{.status.loadBalancer.ingress[0].ip}'
   ```
2. Create an A record for `ederbrito.com.br` (and observability subdomains) pointing to that IP
3. Skip the `sre/common/terraform/dns` module entirely

## Cost Breakdown

| Resource | Always Free | Cost |
|----------|-------------|------|
| VM.Standard.A1.Flex × 2 | Yes | $0 |
| VCN, Subnets, Internet Gateway | Yes | $0 |
| NAT Gateway | Yes | $0 |
| Service Gateway | Yes | $0 |
| OKE BASIC_CLUSTER (control plane) | Yes | $0 |
| Object Storage (10GB) | Yes | $0 |
| OCI Load Balancer | Yes | $0 |
| OCI DNS Zone | No | ~$0.50/month |
| Data Transfer (first 10TB/month) | Yes | $0 |
| **Total with OCI DNS** | | **~$0.50/month** |
| **Total with external DNS** | | **$0/month** |

## Cleanup

Destroy in order to avoid orphaned resources:

```bash
# 1. DNS
cd sre/common/terraform/dns && terraform destroy

# 2. Kubernetes workloads
kubectl delete -f sre/frontend/
kubectl delete -f sre/database/cluster.yaml
kubectl delete -f sre/common/kubernetes/

# 3. Cluster and networking
cd sre/common/terraform/k8s && terraform destroy
```

> **Warning**: `terraform destroy` permanently deletes all provisioned resources. Back up any stateful data first.

## Troubleshooting

**Terraform init fails**
```bash
oci iam region list   # verify CLI is configured
oci os bucket get --bucket-name terraform-state --namespace <namespace>
```

**`kubectl` cannot reach the cluster**
```bash
oci ce cluster create-kubeconfig \
  --cluster-id <ocid> --file ~/.kube/config \
  --region sa-saopaulo-1 --token-version 2.0.0 \
  --kube-endpoint PUBLIC_ENDPOINT
```

**Istio ingress LB stuck in `<pending>`**
- OCI load balancer provisioning takes 3-5 minutes
- Check security list rules allow ports 80 and 443 on the load balancer subnet
- Verify the load balancer subnet has a route to the Internet Gateway
- Confirm `istio-ingressgateway` is running in `istio-system`

**Pods stuck after Flannel → Cilium cutover**
- Restart nodes or recreate the node pool if CNI conflists are stale
- Check `kubectl -n kube-system get pods -l k8s-app=cilium`

**DNS not resolving**
- Confirm the A record points to the Istio ingress LB IP
- Wait for TTL expiry (default: 300s)
- Re-run `terraform apply` in the DNS module if using OCI DNS

**cert-manager not issuing certificates**
- DNS must be propagated before ACME HTTP-01 challenges can complete
- Check logs: `kubectl logs -n cert-manager -l app=cert-manager`
- Check `CertificateRequest` and `Order` resources for error messages
- The ClusterIssuer solver is HTTP-01 with ingress class `istio`

**Node shows `NotReady`**
```bash
kubectl describe node <name>
```
Verify security list rules allow communication between the worker node subnet and the API endpoint subnet, and that NAT Gateway routing is correct.

**Frontend pod not starting**
```bash
kubectl describe pod -n ederbrito -l app=frontend
```
Most common cause: missing `dockerhub-secret` in the `ederbrito` namespace. See [Frontend Deployment](#frontend-deployment).

**Missing `node_*` metrics or empty Grafana Nodes dashboard**
- Confirm Node Exporter is Running: `kubectl get ds/node-exporter -n observability`
- Confirm the Prometheus `node-exporter` job is up (Status → Targets)
- Series should include `cluster="ederbrito"` and `node` / `instance` equal to the Kubernetes node name
- After changing `prometheus.yaml`, restart Prometheus so the ConfigMap remounts: `kubectl rollout restart deploy/prometheus -n observability`
- After editing `sre/dashboards/`, regenerate `grafana-dashboards.yaml` and re-apply it so Grafana reloads the files
- `kube_node_info` comes from kube-state-metrics in `kube-system` (platform Helm install), not from Node Exporter

**Missing logs in Loki / Grafana Explore**
- Alloy must be Running on each node: `kubectl get ds/alloy -n observability`
- Loki retention is **72h**; older samples are rejected and compacted away
- Check Alloy → Loki push errors: `kubectl logs -n observability -l app.kubernetes.io/name=alloy --tail=100`

**cAdvisor CrashLoop / noisy factory logs**
- On OKE (CRI-O), failed docker/podman/containerd factory registration is expected
- Ensure mounts include `/var/run/crio`, `/var/lib/containers`, and `/var/log` (see `cadvisor.yaml`)

## Important Notes

- **ARM architecture**: All nodes are ARM64 (`aarch64`). Container images must be built for `linux/arm64` or provide a multi-arch manifest.
- **Idle reclamation**: Oracle may reclaim Always Free instances that are idle for extended periods. Keep workloads running or schedule periodic activity.
- **Not for production**: Single region, single AZ, no automated failover or backups. Suitable for personal projects and learning environments.
- **Load balancer shape**: 10Mbps is used to stay within free tier limits. Upgrade the shape annotation if you need more throughput (this will incur cost).
- **Trial period**: The 30-day $300 trial credit expires. Switch to Pay-As-You-Go before it does — Always Free resources remain free indefinitely on PAYG accounts.
- **AI agents**: See root [`AGENTS.md`](../AGENTS.md) and `.cursor/rules/` for edit boundaries.
