# microservices-infra

Terraform for the **live Kubernetes cluster** backing the microservices demo
(frontend, auth-service, payment-service — each in its own repo).
---

## 1. What the application does (background, lives in other repos)

The app is intentionally tiny so the focus stays on the *architecture*, not the
business logic: 
**This repo only contains the Terraform for the cluster they run on.**

---

## 2. Project layout (multiple repositories)

The project is split into **independent service repositories** plus this
**infrastructure-only** directory.

```
~/microservices-frontend-service/   # Frontend service repo (Node/Express BFF)
~/auth-service/                      # Auth service repo (Node) + its own Postgres
~/payment-service/                   # Payment service repo (Python/Flask) + its own Postgres

~/microservices-infra/   (THIS DIRECTORY — infra only)
├── oci-uk/                   # Terraform: the live cluster (OCI, UK London, k3s on 2 Arm nodes)
│   ├── providers.tf / variables.tf / network.tf / compute.tf / registry.tf
│   ├── outputs.tf             # SSH / kubeconfig / OCIR hints
│   └── terraform.tfvars       # real credentials — gitignored, not committed
└── README.md                 # this file
```
---

## 3. The microservices patterns in play

- **Backend‑for‑Frontend (BFF) / API gateway** — the frontend pod is the single
  public entry point and fans out to internal services.
- **Service discovery via DNS** — short service names resolved by the cluster's
  internal DNS, no service registry needed.
- **ClusterIP isolation** — backends are *never* exposed publicly; only reachable
  from inside the cluster.
- **Config via environment** — backend URLs injected as env vars (12‑factor).
- **Health probes** — readiness/liveness probes on every workload so Kubernetes
  only routes traffic to healthy pods and restarts broken ones.
- **Resource requests/limits** — every container is sized, enabling the cluster
  autoscaler and preventing noisy‑neighbour problems.

---

## 4. The live infrastructure — OCI (`oci-uk/`)

`oci-uk/` provisions, in **OCI UK London (`uk-london-1`)**, Always Free tier:

- **VCN + public subnet** (`network.tf`).
- **Two Ampere A1 (Arm) instances running k3s** (`compute.tf`): `node1`
  (k3s server / control plane) and `node2` (k3s agent), 2 OCPU / 12 GB each —
  exactly fills the 4 OCPU / 24 GB Always Free envelope. Bootstrapped via
  cloud-init templates.
- **Outputs** (`outputs.tf`) — SSH one-liners, the kubeconfig-fetch command


### Stand it up / tear it down

```bash
cd oci-uk
terraform init
terraform plan
terraform apply

# fetch kubeconfig (see the fetch_kubeconfig_hint output for the exact command)
terraform output -raw fetch_kubeconfig_hint
export KUBECONFIG=$PWD/kubeconfig
kubectl get nodes -o wide
```

Required inputs (`oci-uk/terraform.tfvars`, gitignored — not committed):
`tenancy_ocid`, `user_ocid`, `compartment_ocid`, `fingerprint`,
`private_key_path`, `region`, plus optional sizing/CIDR overrides documented in
`variables.tf`.

---

## 5. Quick local test (no cloud)

Run the whole app stack locally with Docker Compose against a shared Docker
network — see [`LOCAL-SETUP.md`](LOCAL-SETUP.md) for the full walkthrough:

```bash
docker network create microservices-net
# then, in each service repo:
docker-compose up -d --build
```

---

## Security note

`oci-uk/terraform.tfvars`, `oci-uk/ssh_key`, `oci-uk/kubeconfig` and
`oci-uk/terraform.tfstate*` contain **real credentials and cluster access**.
They are already in `.gitignore` — double check `git status` is clean of them
before every commit, and rotate anything that has ever been exposed.
