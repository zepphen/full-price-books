# Dashboard: working notes (extra credit)

Started by Parley on 12/7 (late night) so Aaban can pick it up. Everything here is a first pass: **not run against the live database yet** (Parley's sandbox can't reach Azure). Only `python -m py_compile` was run.

## What exists

| File | Purpose |
|---|---|
| `dashboard/app.py` | Single-file Streamlit app, 4 tabs + a metrics row |
| `dashboard/requirements.txt` | streamlit, pandas, pymysql, certifi |
| `dashboard/secrets.toml.example` | Template for the `[mysql]` secrets block |
| `.gitignore` | Added `**/.streamlit/secrets.toml` (root rule already existed) |

### Pages (tabs)
- **Header metrics**: counts of books, customers, orders, copies in stock.
- **Book sales**: `SELECT ... FROM v_book_sales` (uses the new `unique_customers` column), top-10 bar chart, text filter on genre/author.
- **Stock levels**: slider threshold (default 5, same as query 8), low-stock table, full list in an expander.
- **Revenue report**: date pickers → `CALL sp_revenue_report(start, end, @rev)`, then `SELECT CAST(@rev AS DECIMAL(10,2))` on the same connection. Shows the per-order table and the total.
- **Price history**: `price_history` joined to `inventory`, newest first. Empty after `05_reset_data.sql`.

Not built: an order form calling `sp_add_order`. Left out on purpose because it writes data and would need a user with write access; the app is read-only. Could be added later behind a separate user if wanted.

## Design decisions (and why)
- **PyMySQL, not SQLAlchemy / st.connection**: fewer moving parts; `CALL` with an OUT param is easy with a raw cursor (run CALL, drain `nextset()`, then `SELECT @rev` on the same connection).
- **TLS via `certifi`**: Azure Flexible Server enforces TLS by default; its cert chains to DigiCert Global Root, which is in certifi's bundle. If the connection fails with an SSL error, try downloading `DigiCertGlobalRootCA.crt.pem` from Microsoft and pointing `ssl={"ca": ...}` at it.
- **`@st.cache_data(ttl=60)`**: avoids hammering the DB on every widget change; data is at most 60 s stale.
- **Errors**: if the first query fails, the app shows `st.error` with the message and stops.
- `st.bar_chart(..., horizontal=True)` needs Streamlit ≥ 1.37 (pinned in requirements).

## Run locally
```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r dashboard/requirements.txt
mkdir -p .streamlit && cp dashboard/secrets.toml.example .streamlit/secrets.toml   # then fill it in
streamlit run dashboard/app.py
```
Run from the repo root so Streamlit finds `.streamlit/secrets.toml`.

## Deploy (Streamlit Community Cloud)
1. share.streamlit.io → New app → repo `zepphen/full-price-books`, branch `main`, main file `dashboard/app.py`. It picks up `dashboard/requirements.txt` automatically.
2. Advanced settings → Secrets: paste the `[mysql]` block with the real values.
3. Private repo: Streamlit Cloud needs GitHub access to it. The grader also needs the repo link to work → make the repo public (check history for secrets first) or add the professor/TA.

## Azure side
- Networking → public access on, firewall rule for Streamlit Cloud. It has no fixed IPs, so the rule probably has to be 0.0.0.0–255.255.255.255. That's why the read-only user matters.
- Read-only user (run as admin in DataGrip; Parley can't do user/permission changes):
  ```sql
  CREATE USER 'dashboard_ro'@'%' IDENTIFIED BY '<strong password>';
  GRANT SELECT ON <db_name>.* TO 'dashboard_ro'@'%';
  GRANT EXECUTE ON PROCEDURE <db_name>.sp_revenue_report TO 'dashboard_ro'@'%';
  GRANT EXECUTE ON FUNCTION  <db_name>.fn_order_total   TO 'dashboard_ro'@'%';
  ```
  `sp_revenue_report` only reads, so EXECUTE + SELECT is enough. If the procedures were created with `SQL SECURITY DEFINER` (MySQL default), EXECUTE alone is enough for the call itself.

## To verify before submitting
- [ ] App loads locally against Azure; all 4 tabs show data.
- [ ] Revenue total matches `CALL sp_revenue_report(...); SELECT CAST(@rev AS DECIMAL(10,2));` in DataGrip for the same dates.
- [ ] Deployed URL works in a private/incognito window.
- [ ] Final submission includes: repo link, live link, run instructions (the "Run locally" section above can be copied).

## Plan: CI/CD, branch deployments, hosting, domain

Added 12/7 at Aaban's request. Everything below is a plan; none of it is set up yet. Hosting and pricing details are from memory, so **check each provider's current docs and pricing** before committing to one.

**Order of work.** The extra credit is due with the final on 12/8, 11:59 PM, and only needs a repo link, a live link and run instructions. Streamlit Community Cloud from `main` covers that tonight. The rest of this section is for after the deadline.

### Branch model (Vercel-style)
| Branch | Deploys to | Purpose |
|---|---|---|
| `dev` | dev URL (e.g. `dev.<domain>`) | Every push auto-deploys, may break |
| `staging` | staging URL (e.g. `staging.<domain>`) | Release candidate, merged from `dev` via PR |
| `main` | production (`<domain>` / `app.<domain>`) | Merged from `staging` via PR, protected branch |
| PR branches | optional per-PR preview URL | Only if the host supports preview environments |

- Protect `main` and `staging` in GitHub: require a PR plus a passing CI check, no direct pushes.
- Each environment gets its own secrets: a `[mysql]` block per host environment, or GitHub Environments (`dev` / `staging` / `production`) with environment-scoped secrets.
- Database: all three share the one Azure DB through the read-only user, which is fine because the app only reads. If write features (the `sp_add_order` form) ever arrive, give staging and dev a separate database or schema (for example `fpb_staging`, loaded with `01` + `04` + `05`) so testing can't touch production data.

### CI (GitHub Actions): `.github/workflows/ci.yml`
Runs on every push and PR to `dev` / `staging` / `main`:
1. **Lint/compile**: `pip install -r dashboard/requirements.txt ruff`, `ruff check dashboard`, `python -m py_compile dashboard/app.py`.
2. **SQL smoke test**: a `mysql:8.0` service container; load `sql/01_create_schema.sql`, `sql/04_triggers_procedure_function.sql` (needs the `DELIMITER` lines handled, so pipe it through the `mysql` CLI and don't use a Python driver), then `sql/05_reset_data.sql`. Then run `sql/03_queries.sql` and the trigger checks (oversell must error, stock must drop and come back). This catches schema and trigger regressions on every change, not just dashboard bugs.
3. **App smoke test** (optional): `streamlit.testing.v1.AppTest` against the CI MySQL container, with secrets pointing at `127.0.0.1`.

Skeleton:
```yaml
name: ci
on:
  push: { branches: [dev, staging, main] }
  pull_request: { branches: [dev, staging, main] }
jobs:
  test:
    runs-on: ubuntu-latest
    services:
      mysql:
        image: mysql:8.0
        env: { MYSQL_ROOT_PASSWORD: ci, MYSQL_DATABASE: fpb }
        ports: ["3306:3306"]
        options: --health-cmd="mysqladmin ping -pci" --health-interval=5s --health-retries=20
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: { python-version: "3.12" }
      - run: pip install -r dashboard/requirements.txt ruff
      - run: ruff check dashboard && python -m py_compile dashboard/app.py
      - name: Load schema, automation and data
        run: |
          for f in sql/01_create_schema.sql sql/04_triggers_procedure_function.sql sql/05_reset_data.sql; do
            mysql -h127.0.0.1 -uroot -pci fpb < "$f"
          done
      - run: mysql -h127.0.0.1 -uroot -pci fpb < sql/03_queries.sql > /dev/null
```
Check before trusting it: whether `04`'s demo section at the bottom runs cleanly in CI (it ends with statements that are *meant* to fail, which would fail the job). If it doesn't, split the demos into their own file or stop the CI load before `DEMONSTRATIONS`.

### CD: deploy per branch
For hosts that deploy from GitHub on their own (Render, Railway, Streamlit Cloud), CD is just "connect the branch in the host's dashboard". For others, add `.github/workflows/deploy.yml`, triggered on push to `dev` / `staging` / `main`, with `environment: ${{ github.ref_name }}` so each branch uses its own secrets and its own target app.

Add a **`Dockerfile`** (python:3.12-slim, `pip install -r dashboard/requirements.txt`, `streamlit run dashboard/app.py --server.port $PORT --server.address 0.0.0.0`) so the app isn't tied to one host.

### Hosting candidates
| Host | Branch/preview deploys | Custom domain | Notes |
|---|---|---|---|
| **Streamlit Community Cloud** | One app per branch, each with its own `*.streamlit.app` URL (manual setup) | **No custom domains** as far as I know | Free, quickest; the right choice for the 12/8 submission |
| **Render** | Auto-deploy per branch (one service per env); PR preview environments | Yes | Docker or native Python; I believe it publishes outbound IP ranges, which would help the Azure firewall. Free tier sleeps |
| **Railway** | Environments plus PR environments | Yes | Closest to the Vercel feel; usage-based pricing |
| **Fly.io** | Via GitHub Actions (`flyctl deploy`), one app per env | Yes | Static egress IPs available, so a tight Azure firewall rule is possible |
| **Azure App Service / Container Apps** | Deployment slots (App Service, paid tiers) or revisions | Yes | Same cloud as the DB, and the firewall can allow Azure services; student credits may cover it |
| **Google Cloud Run** | Revisions with tagged URLs per branch | Yes | Static egress needs a VPC connector + Cloud NAT (extra cost) |

Things to compare: (1) can the Azure firewall be narrowed to the host's egress IPs instead of 0.0.0.0/0, (2) WebSocket support (Streamlit needs it; all of the above support it), (3) cold starts on free tiers, (4) cost after student credits.

Leaning: **Render or Railway** for the branch-per-environment workflow with a custom domain, and **Streamlit Cloud** kept as the zero-cost fallback.

### Domain + DNS
- Setup: **Namecheap as registrar**, with the domain's nameservers pointed at **Cloudflare**, so Cloudflare is the authoritative DNS. In that setup Namecheap only holds the registration; the "name servers" are Cloudflare's.
- Records: `@` / `app` → prod host, `staging` → staging host, `dev` → dev host (CNAMEs to the host-provided targets; Cloudflare CNAME flattening handles the apex).
- Cloudflare proxy (orange cloud): works with WebSockets. Set SSL/TLS mode to **Full (strict)**, because "Flexible" causes redirect loops with hosts that force HTTPS. Some hosts need the record DNS-only (grey cloud) until their certificate is issued.
- Optional: Cloudflare Access in front of `dev.` and `staging.` so only the team can open them.

**Name candidates (availability NOT checked: Parley can't reach WHOIS/registrars; check on Namecheap):**
`fullpricebooks.com` · `fullpricebooks.app` · `fullpricebooks.dev` · `fullprice.books` · `fpbooks.app` · `fullpricebookstore.com` · `nodiscountbooks.com` · `fullpricebooks.store`
Note: `.app` and `.dev` are HSTS-preloaded (HTTPS only), which is fine behind Cloudflare.

## Open ideas
- Chart of revenue by month or by genre.
- Price-history line chart per book once there are more rows.
- `sp_add_order` form (needs a write user; see above).
