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

## Open ideas
- Chart of revenue by month or by genre.
- Price-history line chart per book once there are more rows.
- `sp_add_order` form (needs a write user; see above).
