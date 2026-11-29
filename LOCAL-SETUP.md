# Running the microservices locally (Docker)

This guide runs the **whole app on your machine** using Docker, with each
microservice kept in its **own separate repository** and built independently —
exactly how they are developed and deployed in real life. There is intentionally
**no single, mono `docker-compose`** that owns everything. Instead, each service
has its own compose file, and they all attach to one **shared Docker network**.

## The design

```
                         ┌──────────────── your machine ────────────────┐
                         │                                               │
  Browser ─:8088─▶ frontend ─┐   (repo: ~/microservices-frontend-service)               │
                         │      │                                        │
                         │      │  docker network: microservices-net     │
                         │      ├──▶ auth-service ──▶ auth-db (postgres)  │  (repo: ~/auth-service)
                         │      └──▶ payment-service ─▶ payment-db (pg)   │  (repo: ~/payment-service)
                         │                                               │
                         └───────────────────────────────────────────────┘
```

| Repo                  | Service           | Stack            | Port (host) | Own database        |
| --------------------- | ----------------- | ---------------- | ----------- | ------------------- |
| `~/microservices-frontend-service` | `frontend`        | Node/Express     | `8088`      | –                   |
| `~/auth-service`      | `auth-service`    | Node/Express     | `3000`      | `auth-db` (Postgres)|
| `~/payment-service`   | `payment-service` | Python/Flask     | `5000`      | `payment-db` (Postgres)|

### Why a shared external network (and not one big compose file)?

Each service is a **separate repository** owned, built, and deployed on its own.
Putting them in one `docker-compose.yml` would couple them back together. The
clean microservices approach is:

1. Create **one shared network** once:  `docker network create microservices-net`
2. Each repo's compose file declares that network as `external: true` and
   attaches its containers to it.
3. Containers then resolve each other **by name** (Docker's built-in DNS), so the
   frontend reaches `http://auth-service:3000` and `http://payment-service:5000`
   even though they come from different compose projects.

Each service also owns its **own PostgreSQL database** (database-per-service — a
core microservices principle). The databases are never shared between services.

## How a request flows

1. Browser loads `http://localhost:8088` (the frontend) and you click a button.
2. The browser calls `/api/auth` (or `/api/payment`) **on the frontend**.
3. The frontend pod can't be bypassed by the browser to reach internal services,
   so it **proxies** the call over `microservices-net` to `auth-service:3000`.
4. `auth-service` queries **its own** `auth-db` Postgres and returns success JSON.
5. The frontend relays that JSON back to the browser, which displays it.

## Run it

### 0. One-time: create the shared network

```bash
docker network create microservices-net
```

### 1. Start the auth service (its own repo)

```bash
cd ~/auth-service
docker-compose up -d --build
```

### 2. Start the payment service (its own repo)

```bash
cd ~/payment-service
docker-compose up -d --build
```

### 3. Start the frontend (this repo)

```bash
cd ~/microservices-frontend-service
docker-compose up -d --build
```

### 4. Open the app

Visit **http://localhost:8088** and click **Call Auth Service** /
**Call Payment Service**. You should see a `success` response that includes
`"db": "connected"`.

Direct API checks (optional):

```bash
curl http://localhost:3000/     # auth-service
curl http://localhost:5000/     # payment-service
```

## Stopping / cleaning up

```bash
# in each repo folder:
docker-compose down            # stop containers, keep DB data
docker-compose down -v         # also delete the database volume

# when completely done:
docker network rm microservices-net
```

## Next steps

Once this runs cleanly locally, the same containers can be pushed to a registry
and deployed to Oracle Cloud (k3s), and wired into a Jenkins CI/CD pipeline.
