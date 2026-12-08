# Full Price Books: database and SQL backlog

Issues with the database and SQL that were pushed back, worked around or are still open.
Evidence is `file:line` in this repo, checked against the files on 12/8. Items about the live
Azure database could not be checked from the repo and are marked as such.

Status key: **Resolved**, **Worked around** (works, but the cause is still there), **Open**.

---

## A. Raised on 12/7

### A1. `inventory.average_rating`: repo schema and live schema disagree (Open)
- **What:** The live DB was changed (by David) to `average_rating DECIMAL(10,1) NULL DEFAULT NULL` (verified on live 12/8: the precision changed too, not only the default). The repo still has `DECIMAL(2,1) NOT NULL DEFAULT 1`.
- **Evidence:** `sql/01_create_schema.sql:48`. The backup has the old definition too: `backup/Full_Price_Books_Workbench_Export.sql:168` (`NOT NULL DEFAULT '1.0'`). The live change itself can't be seen from the repo.
- **Impact:** Building from the repo or restoring the backup gives a different schema from the one being graded or demoed. Comments still say the rating is always 1 to 5 (`01:39-40`, `04:365`). `05_reset_data.sql` gives every book a rating, so the data looks the same either way.
- **Fix:** Pick one definition for both precision and nullability. `DECIMAL(2,1)` is the tighter fit for a 1.0 to 5.0 rating; if the team keeps it, ALTER live back to (2,1) as well. Then change `01:48` (e.g. `average_rating DECIMAL(2, 1) DEFAULT NULL`), update the two comments (the CHECK at `01:58-59` already allows NULL), and take a new Workbench export.

### A2. Workbench backup is stale (Open)
- **What:** The backup is from before the 12/7 changes.
- **Evidence:** `backup/...Export.sql:594` (dump completed 2026-11-25). Its `v_book_sales` (`:580`) has no `unique_customers` column. `average_rating` is still NOT NULL (`:168`).
- **Impact:** README "Option 1: restore the backup" (`README.md:77`) builds a database that doesn't match the repo SQL or the live DB.
- **Fix:** Take a new export from live after A1 is settled and commit it. Check that DEFINERs and credentials are stripped before committing.

### A3. Deleting an order that still has lines fails with error 1451 (Worked around)
- **What:** `fk_order_details_orders` has no `ON DELETE CASCADE`, so `DELETE FROM orders` fails while the order still has `order_details` rows.
- **Evidence:** `sql/01_create_schema.sql:121-123`. The workaround (delete lines first) is at `sql/04_...sql:546-549` and `sql/06_demo_one_liners.sql:54-57`. `04:546-547` explains why lines are deleted first, but nothing tracked mentions error 1451 or why there's no cascade.
- **Impact:** This is by design: deleting lines first fires the DELETE trigger, so stock is restored. A cascade would skip the trigger, because MySQL doesn't fire triggers for cascaded FK actions. The design isn't documented anywhere that's tracked.
- **Fix:** Keep the FK as it is. Add a sentence to the `01` header or README explaining why deletes go lines first and why there is no cascade.

### A4. Changing quantity on an order line doesn't adjust stock (Worked around, documented)
- **What:** There's no `UPDATE` trigger on `order_details`. The intended path is delete and re-add.
- **Evidence:** Documented at `sql/04_...sql:28-31` and `docs/queries_automation_outline.txt:37-38`. Only INSERT/DELETE triggers exist (`04:90`, `04:156`).
- **Impact:** A direct `UPDATE order_details SET quantity = ...` quietly leaves stock wrong.
- **Fix (post-deadline):** Add a `BEFORE UPDATE` trigger that applies `NEW.quantity - OLD.quantity` and checks stock. Also handle an ISBN change on the same line.

### A5. `sp_revenue_report` OUT value shows extra decimals (Worked around, display only)
- **What:** `SELECT @rev` shows more decimals because user variables don't keep the `DECIMAL(10,2)` type.
- **Evidence:** Workaround at `sql/04_...sql:211-212, 481, 485` and `06:32, 34`. The outline still shows the plain form: `docs/queries_automation_outline.txt:31` (`SELECT @rev;`).
- **Impact:** Display only. The stored value is correct.
- **Fix:** Change the outline example to `SELECT CAST(@rev AS DECIMAL(10, 2));`. Nothing to change in the procedure.

### A6. `price_history` baseline: reset reloads 2 leftover demo rows (Worked around; corrected)
- **Correction:** The report said "after a reset it's empty". It isn't. `05_reset_data.sql` truncates `price_history` (`05:12`) and then inserts 2 rows (`05:661-663`). Both are for ISBN 9780006167242 (+2.00 and then back), dated 2026-11-26. They are leftovers from an earlier run of the 04 demo (same rows in `backup:349`).
- **Evidence:** The 04 demo picks the best-stocked book (`04:418`). After a reset that is 9780006167242 again (stock 57, lowest ISBN on the tie), and each demo run adds 2 more rows (`04:444-450`), as the 04 header admits (`04:412-413`).
- **Impact:** After `05` plus the demo, Demo 2d (`04:452-457`, `06:24`) lists 4 rows, but the comment at `04:452` says "exactly the two price changes". Building from 01/02a/02b/04 (README Option 2) gives 0 rows instead, so the two build paths have different baselines.
- **Fix:** Pick one. Either remove the `INSERT INTO price_history` from 05 (empty log after reset, so the demo shows exactly 2) or add a few real sample rows to 02a. Reword `04:452` either way.

### A7. 04 can't be run end to end without errors (Open)
- **What:** Demo 8 deliberately runs 3 failing statements at the end of the file.
- **Evidence:** `sql/04_...sql:558-591`. 06 does the same at `06:59-67`.
- **Impact:** Loading 04 with `mysql < 04_...sql` or in CI stops with a non-zero exit after all objects and earlier demos have run. Any automated build reports a failure.
- **Fix:** Move the DEMONSTRATIONS section (`04:407-591`) to its own demo file (or merge into 06), leaving 04 as object definitions only. Alternatively, mark Demo 8 as manual and have CI load 04 with `--force`.

### A8. ERD types don't match the SQL ("Book Geners" typo already fixed)
- **Typo: Resolved.** `docs/schema.drawio` and `docs/erd.png` both say "Book Genres". "Geners" doesn't appear in the drawio XML.
- **Type mismatches: Open.** From the drawio labels and the PNG:
  - Inventory `buyPrice (DECIMAL (10, 2))`. Real type: `DECIMAL(6,2)` (`01:46`).
  - Inventory `averageRating (DECIMAL (10, 1))`. Matches live but not the repo (`DECIMAL(2,1)` at `01:48`); settle with A1.
  - Price History `changedAt (DATE)`. Real type: `DATETIME` (`04:57`).
  - Customers `address (VARCHAR 50)`. Real type: `VARCHAR(100)` (`01:71`). Not on the team's list.
- **Impact:** The submitted diagram doesn't match the schema.
- **Fix:** Edit the four labels in `schema.drawio` and re-export `erd.png`. If A1 goes nullable, consider marking averageRating as optional.

### A9. Demo and outline files are not in the repo (Open)
- **Evidence:** `git status` shows `sql/06_demo_one_liners.sql` and `docs/queries_automation_outline.txt` as untracked.
- **Impact:** Teammates can't see the demo script, and it's missing from the submission.
- **Fix:** Commit 06, and add it to the README file list (`README.md:66` area). Decide whether the outline (a "starting outline") belongs in the repo.

### A10. `v_book_sales.unique_customers` (Resolved in repo; backup stale)
- **Evidence:** `sql/04_...sql:397` (`COUNT(DISTINCT o.customer_id)`), commit 1d716c3. Not in the backup (see A2).

---

### A11. Leftover demo data on the live DB (Open; found 12/8 by the reviewer)
- **What:** Orders 80 (no lines) and 81 (9780006167242 x2, 9780007136834 x1) dated 2026-12-08, from a demo run that stopped partway (around Demo 7). Stock for those books is 55 and 39 instead of 57 and 40; `price_history` has 4 rows.
- **Impact:** Every report, the view, revenue totals and the dashboard include a fake order. The next demo run picks a different "best-stocked" book.
- **Fix:** Before submitting, run `05_reset_data.sql`, or `DELETE FROM order_details WHERE order_id = 81;` then `DELETE FROM orders WHERE order_id IN (80, 81);` (lines first, so the trigger restores stock). That route leaves the 4 `price_history` rows; only 05 resets them.

## B. Overall / earlier

### B1. Revenue always uses the current price (Open, documented limitation)
- **What:** `order_details` doesn't store the price at sale time, so revenue is quantity x the current `inventory.buy_price`. Any price change rewrites past revenue.
- **Evidence:** Documented at `04:21-26`. Used in `fn_order_total` (`04:186`), `sp_revenue_report` (`04:239`), `v_book_sales` (`04:398`) and `03_queries.sql` #1 (`03:28-32`), #3 (`03:77, 86`) and #7 (`03:141`, labeled "current price"). The only stored copy of an old price is `price_history`.
- **Impact:** Historical reports aren't stable: raising a price raises the revenue of every past order of that book. The demo isn't affected, because 2c puts the price back before the reports run.
- **Fix (post-deadline):** Add `order_details.unit_price DECIMAL(6,2) NOT NULL`, set by the INSERT trigger from `buy_price`, and compute revenue from it.

### B2. No cost price, so no profit (Open, out of scope)
- **Evidence:** `04:23-25`. `inventory` has only `buy_price` (`01:46`), which the code treats as the selling price. The name suggests the store's purchase cost.
- **Fix:** Add `cost_price` (and possibly rename `buy_price` to `sale_price`) if profit reports are ever needed.

### B3. No CHECK on ISBN format (Open)
- **Evidence:** `isbn VARCHAR(13)` with no CHECK (`01:42`). The same applies to the `isbn` columns in `order_details`, `book_authors`, `book_genres` and `price_history`, but the FKs cover those.
- **Impact:** Values like `'123'` or ones containing letters can be inserted into `inventory`. Current data is fine (all 51 ISBNs are 13 digits).
- **Fix:** `ALTER TABLE inventory ADD CONSTRAINT chk_inventory_isbn CHECK (isbn REGEXP '^97[89][0-9]{10}$');`

### B4. `publishers.publisher_name` not UNIQUE (Open)
- **Evidence:** `01:32`. Compare `genres`, which has `uq_genres_genre_name` (`01:107-108`).
- **Impact:** The same publisher can be entered twice. No duplicates in the current 35 rows (checked).
- **Fix:** `ALTER TABLE publishers ADD CONSTRAINT uq_publishers_publisher_name UNIQUE (publisher_name);`

### B5. Very little `price_history` sample data (Open)
- **Evidence:** 0 rows from the 02a/02b build. After a reset there are 2 rows, both demo leftovers on one book (see A6).
- **Fix:** Add a handful of realistic price changes across several books (in 02a or 05) so the log has something to show.

### B6. Reset script keeps a second hand-maintained copy of the data (Worked around)
- **What:** 05 inserts every book with stock 1000 (`05:169+`) so the INSERT trigger can't reject the order history. It then sets the real stock back with a hard-coded CASE (`05:465-532`, explained at `05:313-316`).
- **Evidence:** Today 05 matches 02a/02b exactly: same inventory rows apart from the placeholder stock, the CASE values equal 02a's stock, and orders, order_details, authors, genres, publishers, customers and both link tables all match (checked with a script). 05 has no header comment and no `USE`.
- **Impact:** If the data is regenerated with `scripts/02_fetch_books.py`, 05 has to be updated by hand or the reset silently differs. It also needs `price_history` (from 04) to exist, or `TRUNCATE` fails at `05:12`.
- **Fix:** Generate 05 from the same script, or make 05 drop the triggers, source 02a/02b and then re-run 04. Add a header with the run requirements.

### B7. Scripts assume the right database is already selected (Open, low)
- **Evidence:** `01:25` is `CREATE DATABASE full_price_books_db` without `IF NOT EXISTS`, so running 01 a second time fails. `01:26` then runs `USE full_price_books_db`, which silently switches the session to that database. The live DB has a different name (`01:19-22`). 02a, 02b, 03, 04 and 05 have no `USE`.
- **Impact:** Running a file in the wrong session or default schema creates or deletes objects there. 05 truncates every table in whatever schema is current.
- **Fix:** Add `IF NOT EXISTS`. Say in the README to select the schema first, or add a commented-out `USE` line at the top of 05.

### B8. INSERT trigger gives a raw FK error for an unknown ISBN (Open, low)
- **Evidence:** `04:103-111`. For an ISBN not in `inventory`, `v_in_stock` is NULL and `NULL < qty` isn't true, so no SIGNAL fires. The insert then fails on the FK with error 1452. `sp_add_order` checks this itself (`04:324-327`), so only direct inserts are affected.
- **Fix:** Add `IF v_in_stock IS NULL THEN SIGNAL ... 'Book is not in inventory.'`

### B9. `sp_add_order` edge cases (mostly handled; two unverified risks)
- **Handled:** duplicate ISBN in one call (`04:332-336`), unknown ISBN (`04:324`), non-numeric or zero quantity (`04:328`), empty list (`04:299`), unknown customer (`04:295`), trailing comma (the loop ends cleanly), all-or-nothing rollback (`04:287-292`).
- **Risk 1:** `v_isbn VARCHAR(13)` (`04:283`). Live `sql_mode` includes `STRICT_TRANS_TABLES` (verified 12/8), so a 14+ character ISBN fails with a "data too long" error instead of being truncated. Only the error message is unfriendly.
- **Risk 2:** `START TRANSACTION` (`04:304`) implicitly commits any transaction the caller already had open.
- **Minor:** A huge quantity fails with an out-of-range error rather than the friendly message.
- **Fix:** Declare `v_isbn VARCHAR(100)` and check `CHAR_LENGTH(v_isbn) = 13`. Document that the procedure shouldn't be called inside an open transaction.

### B10. Server dates are UTC (Open, low; verified)
- **Evidence:** live `@@time_zone` is `+00:00`, `@@system_time_zone` is `UTC` (checked 12/8). Also `price_history` rows are stamped `2026-11-26 03:13` (`backup:349`), but the dump finished at `2026-11-25 21:48` local time (`backup:594`). That fits an Azure server running in UTC. `CURDATE()` is used for new orders at `04:308` and `04:422`.
- **Impact:** Orders placed in the evening (US time) get the next day's date, and the `changed_at` times are 6 hours ahead of local time. "Last 90 days" reports shift by one day near midnight.
- **Fix:** Set the Azure `time_zone` server parameter, or note it in the docs.

### B11. Some 03 results change with the date or the current state (Open, low)
- **Evidence:** #10 uses `CURRENT_DATE - INTERVAL 6 MONTH` (`03:202`), so its output drifts with no data change. The latest order is 2026-10-29. #8 (`03:156`) and every stock column read live stock. #1 and #3 read the live price (B1). After running `05` the results are repeatable on a given day.
- **Minor query nits:** #3 shows `0` as Average_Rating for a publisher with no books, although ratings are 1 to 5 (`03:71-74`). #7's `WHERE quantity > 0` (`03:146`) turns the LEFT JOINs into inner joins. That is the intended result, but the LEFT JOINs are misleading.
- **Fix:** Say in the #10 comment that the result depends on today's date, or use a fixed reference date for grading.

### B12. Order IDs have gaps after demos (Open, cosmetic)
- **Evidence:** In the backup `orders` has `AUTO_INCREMENT=83` (`backup:311`), but the highest order ID is 79. The demos create orders and then delete them.
- **Fix:** None needed. `05` (TRUNCATE) resets the counter.

### B13. Indexes on FK columns (Not an issue)
- InnoDB creates an index for every FK that lacks one, as the backup shows (`backup:56, 83, 171, 222, 309, 338`). `order_details.order_id` and the link tables' first columns are covered by their PKs. The only unindexed filter is `orders.purchase_date`, which `sp_revenue_report` filters on. That doesn't matter at 79 rows.

### B14. First host (MySQL 5.5 on freesqldatabase.com) couldn't run the automation (Resolved)
- Moved to Azure MySQL 8.0 (backup header: server version `8.0.46-azure`). The 5.5 history can't be seen in the repo.

### B15. Duplicate FK constraint names broke the schema (Resolved)
- All constraint names in `01` are now unique (`fk_<child>_<parent>`). The earlier version isn't in git history, so this can't be checked further.

### B16. Google Books API duplicates and odd editions (Resolved)
- `scripts/02_fetch_books.py:175, 212, 317`: English-only ISBN groups, `langRestrict=en`, and a language check.

### B17. Dashboard needs a read-only DB user and a wide Azure firewall rule (Open, infra)
- **Evidence:** `dashboard/NOTES.md:45-48`. Streamlit Cloud has no fixed IPs, so the firewall rule would be 0.0.0.0 to 255.255.255.255.
- **Impact:** The DB would be reachable from anywhere, protected only by credentials. The read-only user has to be created by an admin.
- **Fix:** Create the read-only user, or host the dashboard somewhere with fixed outbound IPs (Fly.io, a VPS, or Azure with a NAT Gateway, see `dashboard/NOTES.md`, hosting table: Fly.io, Azure, VPS rows).

---

## C. Discord version (#timeline)

```
**DB/SQL backlog: open items** (full list: docs/BACKLOG.md)

**Before submission (due 12/8 11:59 PM)**
▸ Live DB has leftover demo data: orders 80 (empty) and 81 (2 lines, 3 copies), dated 12/8, plus 4 price_history rows. Run 05 before submitting (deleting the orders alone leaves the price_history rows).
▸ average_rating: live is DECIMAL(10,1) NULL DEFAULT NULL, repo 01:48 is DECIMAL(2,1) NOT NULL DEFAULT 1. Pick one and update both.
▸ backup/ export is from 11/25: old average_rating, and v_book_sales has no unique_customers. Re-export after the above.
▸ ERD types are wrong: buyPrice (6,2), changedAt DATETIME, address VARCHAR(100); averageRating follows the average_rating choice. The "Geners" typo is already fixed.
▸ 06_demo_one_liners.sql and queries_automation_outline.txt aren't committed.
▸ Reset (05) reloads 2 leftover demo price_history rows, so Demo 2 shows 4 rows, not "exactly two". Drop them or add real samples.
▸ Outline still says SELECT @rev; use CAST(@rev AS DECIMAL(10,2)).

**Docs only**
▸ Order delete gives error 1451 by design (no CASCADE, so the stock trigger runs). Delete lines first; document it.
▸ Editing order_details.quantity doesn't touch stock. Delete and re-add instead.

**Later**
▸ 04 ends with demos that fail on purpose, so it can't load cleanly in CI. Split the demos out.
▸ Revenue uses the CURRENT price (no unit_price on order_details), and there's no cost column, so no profit.
▸ No ISBN format CHECK; publisher_name not UNIQUE.
▸ Direct insert with an unknown ISBN gives a raw FK error, not the trigger message.
▸ sp_add_order: START TRANSACTION commits the caller's open transaction; a too-long ISBN gives a raw error.
▸ 05 hand-copies 02a stock; it goes out of sync if the data is regenerated.
▸ Server time is UTC, so evening orders get tomorrow's date.
▸ Dashboard: read-only user plus a wide-open Azure firewall for Streamlit Cloud.
```
