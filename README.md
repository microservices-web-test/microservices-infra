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
├── oci-uk/                   # Terraform: the retired cluster (OCI, UK London, k3s on 2 Arm nodes)
│   ├── providers.tf / variables.tf / network.tf / compute.tf / registry.tf
│   ├── outputs.tf             # SSH / kubeconfig / OCIR hints
│   └── terraform.tfvars       # real credentials — gitignored, not committed
├── aws-ap-southeast-2/        # Terraform: the LIVE cluster (AWS, Sydney, k3s on 2 x86_64 EC2 nodes)
│   ├── providers.tf / variables.tf / network.tf / iam.tf / compute.tf
│   ├── imports.tf              # `import` blocks mapping every resource to the real AWS object
│   │                            # (these were created by hand in the console, then captured
│   │                            # here so Terraform can *adopt* them without recreating anything)
│   └── outputs.tf               # SSH / kubeconfig hints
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
- **Sealed Secrets** — `auth-db-credentials`, `payment-db-credentials` and
  `dockerhub-creds` in `microservices`, plus `alertmanager-kps-config` and
  `grafana-admin` in `monitoring`, are committed to Git encrypted and decrypted
  in-cluster by `sealed-secrets-controller` (kube-system). They were re-sealed
  against the new AWS cluster's sealing key after migrating off OCI.
- **GitOps via ArgoCD** — `auth-service`, `payment-service`,
  `microservices-frontend-service`, `kube-prometheus-stack` and
  `monitoring-extras` are all deployed as ArgoCD Applications (`argocd`
  namespace), synced straight from each service's own repo.

---

## 4. The live infrastructure — AWS (`aws-ap-southeast-2/`)

The cluster moved from OCI to **AWS `ap-southeast-2` (Sydney)**, provisioned by
hand through the AWS console and then codified here with Terraform so the repo
matches reality. **This Terraform has never been applied and is not meant to
create anything** — every resource has a matching `import` block in
`imports.tf` so a future `terraform apply` only *adopts* the existing
infrastructure into state (`terraform plan` currently reports `20 to import, 1
to add (a no-op main-route-table confirmation), 0 to change, 0 to destroy`).

- **VPC** `vpc-0a833ff542b971b88` (`10.0.0.0/16`, tag `Nandul-VPC-for-k3s`) with
  an Internet Gateway, a public subnet for the nodes (`10.0.1.0/24`,
  `my-subnet-01`) and two extra subnets reserved for a future RDS instance.
- **Security groups**: `Nandul-DevOps-Project-security-policies` (22, 443, 80,
  6443, 30000-32767 + all-traffic-from-self) is what the nodes actually use;
  `new-for-rds`, `ecsALBexternal` and `authTaskInternalSecurityGroup` are
  leftovers from an ECS/RDS console experiment, captured so nothing in the
  account is left undocumented.
- **Two EC2 nodes running k3s** (`compute.tf`): `k3s-control-plane`
  (`m7i-flex.large`, Ubuntu 24.04 noble, IAM role `ec2-desribe-role` for
  read-only EC2 describe calls) and `k3s-worker-node` (same shape/AMI). k3s
  itself was installed by hand (not via cloud-init, unlike the old OCI setup).
- **Elastic IP** pinned to the control-plane node so `~/.kube/config`'s server
  address survives stop/start cycles.
- **Outputs** (`outputs.tf`) — SSH one-liners, the kubeconfig-fetch command.

### Verifying the match (no `apply` needed)

```bash
cd aws-ap-southeast-2
terraform init
terraform validate
terraform plan        # dry run only — review the diff, never `terraform apply`
```

```bash
# Confirm what's actually running, independent of Terraform:
export KUBECONFIG=~/.kube/config
kubectl get nodes -o wide
kubectl get all -n microservices
kubectl get sealedsecrets -A
```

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

`aws-ap-southeast-2/` authenticates via the AWS CLI's default credential chain
(no access keys in the repo). `*.tfstate*` and `.terraform/` are gitignored
there too — once you do run `terraform apply` to import, treat the resulting
state file like a credential.

