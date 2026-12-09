# Full Price Books Dashboard

A read-only Streamlit dashboard on top of the Full Price Books MySQL 8 database (Azure Database for MySQL). It only reads data and never writes to the database.

- **Live app:** https://fullpricebooks.com
- **Repository:** https://github.com/zepphen/full-price-books

## What it shows

| Section | Source in the database |
|---|---|
| Summary metrics | Counts of books, customers, orders and copies in stock |
| Book sales | The `v_book_sales` view |
| Stock levels | `inventory`, with an adjustable low-stock threshold |
| Revenue report | The stored procedure `sp_revenue_report(start, end, @total)` for a chosen date range |
| Price history | The `price_history` table, which a trigger fills whenever a book's price changes |

## Run locally

You need Python 3.12 (3.11 to 3.14 also work) and network access to the database. Run every command from the **repository root**, so Streamlit finds `.streamlit/secrets.toml`.

**macOS / Linux**
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r dashboard/requirements.txt
mkdir -p .streamlit
cp dashboard/secrets.toml.example .streamlit/secrets.toml   # then fill in the real values
streamlit run dashboard/app.py
```

**Windows (PowerShell)**
```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r dashboard\requirements.txt
New-Item -ItemType Directory -Force .streamlit | Out-Null
Copy-Item dashboard\secrets.toml.example .streamlit\secrets.toml   # then fill in the real values
streamlit run dashboard\app.py
```
If PowerShell blocks the activate script, run `Set-ExecutionPolicy -Scope Process RemoteSigned` first.

Then open http://localhost:8501 in a browser.

### Secrets

`.streamlit/secrets.toml` is gitignored. It holds one block:

```toml
[mysql]
host = "YOUR-SERVER.mysql.database.azure.com"
port = 3306
user = "dashboard_ro"
password = "CHANGE-ME"
database = "YOUR_DATABASE_NAME"
```

The connection uses TLS (Azure requires it), verified with the `certifi` CA bundle.

## Database user (read-only)

Use a dedicated read-only user, never the admin login. Run these as the admin:

```sql
CREATE USER 'dashboard_ro'@'%' IDENTIFIED BY '<strong password>';
GRANT SELECT ON <db_name>.* TO 'dashboard_ro'@'%';
GRANT EXECUTE ON PROCEDURE <db_name>.sp_revenue_report TO 'dashboard_ro'@'%';
GRANT EXECUTE ON FUNCTION  <db_name>.fn_order_total   TO 'dashboard_ro'@'%';
```

The Azure server's firewall must also let the host reach it. Streamlit Community Cloud has no fixed outbound IPs, so that rule is usually wide open, which is why the user is read-only.

Grant EXECUTE only on the routines listed above, never `EXECUTE ON <db_name>.*`: the procedures run with their definer's rights, so access to `sp_add_order` would let the dashboard user write orders.

## Deploy on Streamlit Community Cloud

1. Go to https://share.streamlit.io, choose **Create app**, then deploy from the GitHub repo.
2. Repository `zepphen/full-price-books`, branch `main`, main file path `dashboard/app.py`. Dependencies come from `dashboard/requirements.txt`.
3. Open **Advanced settings**: set Python version **3.12** and paste the `[mysql]` block above, with real values, into **Secrets**.
4. Deploy. The theme comes from `.streamlit/config.toml` in the repo.

## Optional: Docker / Render

The `Dockerfile` at the repo root builds the app on `python:3.12-slim` and runs it as a non-root user. Secrets are never put in the image. Supply them when the container starts, either as a file mounted at `/etc/secrets/secrets.toml` or as the whole TOML in the `STREAMLIT_SECRETS_TOML` environment variable (see `dashboard/docker-entrypoint.sh`).

```bash
docker build -t fpb-dashboard .
docker run --rm -p 8501:8501 \
  -v "$PWD/.streamlit/secrets.toml:/etc/secrets/secrets.toml:ro" \
  fpb-dashboard
```

The container listens on `$PORT` (default 8501). Its health check is `/_stcore/health`.

**Render:** `render.yaml` defines one Docker web service, `fpb-dashboard`, deployed from `main`. After creating it (New, Blueprint), add a **Secret File** named `secrets.toml` with the `[mysql]` block. Render mounts it at `/etc/secrets/secrets.toml`.

## Tests

Tests run offline and need no database:

```bash
pip install -r dashboard/requirements-dev.txt
python -m pytest dashboard/tests -q
```

## CI/CD

- **CI:** GitHub Actions (`.github/workflows/dashboard-ci.yml`) runs on every push and pull request that touches the dashboard, the `Dockerfile`, `render.yaml` or `.streamlit/config.toml`. It compiles the app, runs these offline tests and builds the Docker image.
- **CD:** Render deploys `main` automatically, but only after those checks pass (`autoDeployTrigger: checksPass` in `render.yaml`). A red CI run never reaches fullpricebooks.com.
- **Domain:** fullpricebooks.com is on Cloudflare (proxied) in front of the Render service.

## How this dashboard was built (AI use)

Following the course's generative AI guidelines, we disclose that this dashboard was built with agentic coding: the team directed Claude (Anthropic), running through our Parley Discord bot and Claude Code, which wrote and edited code in this repository under our instructions. Every AI-assisted commit is labeled with a `Co-authored-by` line, so the commit history shows exactly which changes it made. The team chose the features, the database objects each page uses, the security model (read-only user, no error details on the public page) and the hosting setup, reviewed the changes, and tested them against our live database. The project report has the full statement.
