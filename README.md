# Gateway

API gateway for the Webshop microservices system. Built with [YARP](https://microsoft.github.io/reverse-proxy/), it routes all incoming HTTP traffic to the appropriate backend services.

**Gateway URL (Docker):** `http://localhost:5000`

## Routes

| Prefix        | Forwards to         |
|---------------|---------------------|
| `/identity/*` | identity-service    |
| `/products/*` | products-service    |
| `/cart/*`     | cart-service        |
| `/inventory/*`| inventory-service   |
| `/orders/*`   | orders-service      |

## Configuration — `.env`

Copy `.env.example` to `.env` before starting:

```
cp .env.example .env
```

Key variables:

| Variable          | Description                                       |
|-------------------|---------------------------------------------------|
| `GATEWAY_PORT`    | Host port the gateway listens on (default `5000`) |
| `CORS_ORIGINS`    | Semicolon-separated allowed origins               |
| `IDENTITY_URL`    | Address of the identity service                   |
| `PRODUCTS_URL`    | Address of the products service                   |
| `CART_URL`        | Address of the cart service                       |
| `INVENTORY_URL`   | Address of the inventory service                  |
| `ORDERS_URL`      | Address of the orders service                     |

When all services run in Docker the defaults point to container names. To debug a specific service outside Docker, uncomment its `host.docker.internal` line instead.

## Running

### All services at once (recommended)

From the `gateway/` directory run the start script:

```powershell
# Start everything
.\start-all.ps1

# Start everything + pgAdmin and Redis Commander
.\start-all.ps1 -DevTools
```

### Gateway only

```powershell
docker compose up -d --build
```

## Debugging locally

1. Make sure every other service is running in Docker (`.\start-all.ps1`).
2. In the gateway `.env`, the default `*_URL` values already point to Docker container names — no change needed.
3. Run the gateway from VS Code (`F5`) or `dotnet run` inside `src/Gateway.API/`.

## Monitoring

### Health Checks

Every API service exposes `GET /health` returning a structured JSON response:

```json
{
  "status": "Healthy",
  "checks": {
    "ordersdb":  { "status": "Healthy", "duration": "00:00:00.012" },
    "rabbitmq":  { "status": "Healthy", "duration": "00:00:00.003" }
  }
}
```

The **HealthChecks UI dashboard** is available at `http://localhost:5000/healthchecks-ui` when the gateway is running. It polls all downstream services every 30 seconds and shows a live red/green/yellow status board.

### Prometheus & Grafana

Each API service exposes `GET /metrics` (prometheus-net format). Prometheus scrapes all services every 15 s.

| Tool        | URL                       | Credentials  |
|-------------|---------------------------|--------------|
| Prometheus  | http://localhost:9090     | —            |
| Grafana     | http://localhost:3000     | admin / admin |

A pre-built **WebShop Microservices** dashboard is auto-provisioned in Grafana showing:
- HTTP request rate per service
- 5xx error rate
- p50/p95 request latency
- Memory usage
- In-flight requests
- GC collection rate

Start Prometheus + Grafana together with the other devtools:

```powershell
.\start-all.ps1 -DevTools
```

Or standalone:

```powershell
docker compose -f docker-compose.devtools.yml up -d
```

### Configuring Grafana

See [**Grafana Configuration**](#grafana-configuration) below.

---

## Dev Tools (pgAdmin, Redis Commander, Prometheus, Grafana)

The file `docker-compose.devtools.yml` in this directory starts:

| Tool              | URL                         | Credentials               |
|-------------------|-----------------------------|---------------------------|
| pgAdmin           | http://localhost:5051       | `PGADMIN_EMAIL` / `PGADMIN_PASSWORD` |
| Redis Commander   | http://localhost:8082       | —                         |
| Prometheus        | http://localhost:9090       | —                         |
| Grafana           | http://localhost:3000       | `GRAFANA_ADMIN_USER` / `GRAFANA_ADMIN_PASSWORD` |

Start them standalone:

```powershell
docker compose -f docker-compose.devtools.yml up -d
```

## Postman Collection

`webshop.postman_collection.json` (in this directory) contains requests for every API endpoint. Import it into Postman — all requests are routed through the gateway at `http://localhost:5000`.

After calling **Login** or **Register**, the `authToken` collection variable is set automatically and used by all authenticated requests.

---

## Grafana Configuration

### First login

1. Open http://localhost:3000 and sign in with `admin / admin`.
2. The **Prometheus** datasource and the **WebShop Microservices** dashboard are auto-provisioned — you will see the dashboard immediately under **Dashboards → Browse**.

### Changing the admin password

Go to **Profile → Change password** (top-right avatar menu). You can also set it at startup via the `GF_SECURITY_ADMIN_PASSWORD` environment variable in `docker-compose.devtools.yml`.

### Adding alert rules

1. Open the **WebShop Microservices** dashboard.
2. Click a panel title → **Edit**.
3. Switch to the **Alert** tab → **+ New alert rule**.
4. Define the condition, e.g.:
   - **Expression:** `sum(rate(http_requests_received_total{code=~"5.."}[5m])) by (job) > 0.1`
   - **Condition:** IS ABOVE 0 for 2 minutes
5. Set a **contact point** (email, Slack, etc.) under **Alerting → Contact points**.
6. Save the alert.

### Adding a contact point (e.g. Slack)

1. Go to **Alerting → Contact points → + Add contact point**.
2. Choose **Slack**, paste your Webhook URL, configure the message template.
3. Click **Test** to verify, then **Save**.
4. Attach the contact point to a **Notification policy** under **Alerting → Notification policies**.

### Importing community dashboards

Browse https://grafana.com/grafana/dashboards and copy a dashboard ID (e.g. **17706** for ASP.NET Core Endpoint Metrics). Then:

1. **Dashboards → Import → Import via grafana.com** → paste the ID → **Load**.
2. Select the `Prometheus` datasource → **Import**.

### Persisting dashboards

Dashboards saved manually in the UI are stored in the `grafana_data` Docker volume and survive container restarts. The auto-provisioned dashboard in `monitoring/grafana/dashboards/webshop.json` is always re-applied on startup (read-only in the UI).
