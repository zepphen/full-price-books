-- =====================================================================
-- 04_triggers_procedure_function.sql
-- Full Price Books -- Step 3: Automation (triggers, stored procedure, view)
--
-- Purpose:
--   Automates the business rules of the bookstore so the database keeps
--   itself consistent without the application having to remember to:
--     1. INSERT trigger  -> selling a book reduces its stock, and an order
--                           can never sell more copies than are in stock
--     2. UPDATE trigger  -> every price change on a book is logged
--     3. DELETE trigger  -> removing a line item from an order (a cancel
--                           or return) puts those copies back in stock
--     4. Function        -> returns the dollar total of one order (a helper
--                           used by the procedure and the demos)
--     5. Procedure       -> revenue report for any date range
--     5b. Procedure      -> place an order for one or more books (with a
--                           quantity each) in one all-or-nothing call
--     6. View            -> one-row-per-book sales summary report that joins
--                           7 tables (the assignment's required view)
--
-- Pricing and revenue: the schema stores one price per book,
-- inventory.buy_price. Everything in this file treats it as the price a
-- customer pays for one copy, so revenue = copies sold x buy_price. (The
-- schema has no cost column, so profit is out of scope; reports use
-- revenue instead.) Because order_details does not store the price at the
-- time of sale, revenue is always calculated at the book's current price.
--
-- Known limitation: changing the quantity on an existing order line
-- (UPDATE order_details SET quantity = ...) does not adjust stock. Orders
-- are changed by deleting and re-adding the line, which the INSERT and
-- DELETE triggers handle.
--
-- Requires: 01_create_schema.sql, 02a_insert_books.sql and
-- 02b_insert_customers_orders.sql to have been run first. Run this file
-- LAST: the stock values in 02a already account for the order history in
-- 02b, so installing the triggers before loading 02b would subtract those
-- sales a second time (and some inserts would be rejected as oversold).
-- This script is safe to re-run: every object is dropped first if it
-- already exists.
--
-- Note on DELIMITER: trigger/procedure/function bodies contain semicolons,
-- so we temporarily switch the statement delimiter to $$ while defining
-- them. MySQL Workbench and DataGrip both understand DELIMITER.
-- =====================================================================


-- =====================================================================
-- SUPPORT TABLE: price_history
-- Stores one row per price change, written automatically by the UPDATE
-- trigger below. Nothing in the application writes to this table directly.
-- =====================================================================
CREATE TABLE IF NOT EXISTS price_history (
    history_id  INT AUTO_INCREMENT,
    isbn       VARCHAR(13)   NOT NULL,
    old_price   DECIMAL(6, 2) NOT NULL,
    new_price   DECIMAL(6, 2) NOT NULL,
    changed_at  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (history_id),
    CONSTRAINT fk_price_history_inventory
        FOREIGN KEY (isbn)
        REFERENCES inventory (isbn)
        ON DELETE CASCADE   -- if a book is removed, its history goes with it
);


DROP TRIGGER   IF EXISTS trg_order_details_before_insert;
DROP TRIGGER   IF EXISTS trg_inventory_after_update;
DROP TRIGGER   IF EXISTS trg_order_details_after_delete;
DROP FUNCTION  IF EXISTS fn_order_total;
DROP PROCEDURE IF EXISTS sp_revenue_report;
DROP PROCEDURE IF EXISTS sp_add_order;

DELIMITER $$

-- =====================================================================
-- 1. INSERT TRIGGER: trg_order_details_before_insert
--
-- Fires:    BEFORE each row is inserted into order_details
--           (i.e. whenever a book is added to a customer's order).
-- Input:    NEW.isbn, NEW.quantity  (the row being inserted)
-- Behavior:
--   * Rejects the line item if quantity is not positive.
--   * Rejects the line item if there are not enough copies in stock,
--     with a readable error message instead of a CHECK-constraint error.
--   * Otherwise subtracts the quantity from inventory.stock, so stock
--     always reflects what has actually been sold.
-- Output:   none (modifies inventory.stock, or raises an error with
--           SIGNAL, which cancels the insert entirely).
-- =====================================================================
CREATE TRIGGER trg_order_details_before_insert
BEFORE INSERT ON order_details
FOR EACH ROW
BEGIN
    DECLARE v_in_stock INT;

    -- A line item must order at least one copy
    IF NEW.quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Order quantity must be at least 1.';
    END IF;

    -- Look up how many copies of this book we currently have
    SELECT stock INTO v_in_stock
    FROM inventory
    WHERE isbn = NEW.isbn;

    -- Block the sale if it would oversell
    IF v_in_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Not enough copies in stock to fill this order.';
    END IF;

    -- Sale is valid: take the copies out of inventory
    UPDATE inventory
    SET stock = stock - NEW.quantity
    WHERE isbn = NEW.isbn;
END$$


-- =====================================================================
-- 2. UPDATE TRIGGER: trg_inventory_after_update
--
-- Fires:    AFTER each row in inventory is updated.
-- Input:    OLD.buy_price (price before the update),
--           NEW.buy_price (price after the update)
-- Behavior: If the price actually changed, writes one row to
--           price_history recording the book, old price, new price,
--           and the time of the change. Updates that do not touch the
--           price (for example stock changes from the triggers above
--           and below) are ignored, so the log only holds real price
--           changes.
-- Output:   none (inserts into price_history).
-- =====================================================================
CREATE TRIGGER trg_inventory_after_update
AFTER UPDATE ON inventory
FOR EACH ROW
BEGIN
    IF OLD.buy_price <> NEW.buy_price THEN
        INSERT INTO price_history (isbn, old_price, new_price)
        VALUES (NEW.isbn, OLD.buy_price, NEW.buy_price);
    END IF;
END$$


-- =====================================================================
-- 3. DELETE TRIGGER: trg_order_details_after_delete
--
-- Fires:    AFTER each row is deleted from order_details
--           (a book removed from an order: cancellation or return).
-- Input:    OLD.isbn, OLD.quantity  (the row that was deleted)
-- Behavior: Adds the quantity back to inventory.stock. This is the
--           mirror image of the INSERT trigger, so stock stays correct
--           whether books are sold or returned.
-- Output:   none (modifies inventory.stock).
-- =====================================================================
CREATE TRIGGER trg_order_details_after_delete
AFTER DELETE ON order_details
FOR EACH ROW
BEGIN
    UPDATE inventory
    SET stock = stock + OLD.quantity
    WHERE isbn = OLD.isbn;
END$$


-- =====================================================================
-- 4. FUNCTION: fn_order_total
--
-- Purpose:  Calculates the dollar total of a single order.
-- Input:    p_order_id INT -- the order to total
-- Output:   DECIMAL(10,2) -- SUM(quantity * buy_price) over every line
--           item in that order; returns 0.00 for an order with no items.
-- Usage:    SELECT fn_order_total(1);
--           SELECT order_id, fn_order_total(order_id) FROM orders;
-- Note:     Uses the book's current buy_price from inventory, because
--           order_details does not store the price at time of sale.
-- READS SQL DATA tells MySQL the function only reads tables (required
-- when the server has binary logging turned on).
-- =====================================================================
CREATE FUNCTION fn_order_total(p_order_id INT)
RETURNS DECIMAL(10, 2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10, 2);

    SELECT COALESCE(SUM(od.quantity * i.buy_price), 0)
    INTO v_total
    FROM order_details od
    JOIN inventory i ON i.isbn = od.isbn
    WHERE od.order_id = p_order_id;

    RETURN v_total;
END$$


-- =====================================================================
-- 5. STORED PROCEDURE: sp_revenue_report
--
-- Purpose:  Revenue report for a date range: the kind of report a store
--           manager would run at the end of a month or quarter.
-- Inputs:   p_start_date DATE -- first purchase date to include
--           p_end_date   DATE -- last purchase date to include
-- Outputs:  * A result set with one row per order in the range:
--             order ID, purchase date, customer full name, number of
--             books, and order total (computed with fn_order_total),
--             newest orders first.
--           * OUT p_total_revenue DECIMAL(10,2) -- the grand total of
--             every order in the range.
-- Errors:   Raises an error if the start date is after the end date.
-- Usage:    CALL sp_revenue_report('2026-10-01', '2026-10-31', @rev);
--           SELECT CAST(@rev AS DECIMAL(10, 2));  -- @ variables don't keep the
--           DECIMAL(10,2) type, so cast to show exactly 2 decimals
-- =====================================================================
CREATE PROCEDURE sp_revenue_report(
    IN  p_start_date    DATE,
    IN  p_end_date      DATE,
    OUT p_total_revenue DECIMAL(10, 2)
)
BEGIN
    IF p_start_date > p_end_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Start date must be on or before end date.';
    END IF;

    -- Per-order breakdown
    SELECT o.order_id,
           o.purchase_date,
           CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
           SUM(od.quantity)                     AS books_sold,
           fn_order_total(o.order_id)             AS order_total
    FROM orders o
    JOIN customers     c  ON c.customer_id = o.customer_id
    JOIN order_details od ON od.order_id   = o.order_id
    WHERE o.purchase_date BETWEEN p_start_date AND p_end_date
    GROUP BY o.order_id, o.purchase_date, c.first_name, c.last_name
    ORDER BY o.purchase_date DESC, o.order_id DESC;

    -- Grand total for the range, returned through the OUT parameter
    SELECT COALESCE(SUM(od.quantity * i.buy_price), 0)
    INTO p_total_revenue
    FROM orders o
    JOIN order_details od ON od.order_id = o.order_id
    JOIN inventory     i  ON i.isbn     = od.isbn
    WHERE o.purchase_date BETWEEN p_start_date AND p_end_date;
END$$


-- =====================================================================
-- 5b. STORED PROCEDURE: sp_add_order
--
-- Purpose:  Encapsulates the store's most common operation: a customer
--           buying one or more books. Placing an order touches two tables
--           in the right order -- the order itself (orders) and one line
--           item per book (order_details) -- and this does it all in one
--           call. Modeled on the "add purchase request" procedure from the
--           class slides, extended with a loop over the books ordered.
-- Inputs:   p_customer_id   the customer placing the order (must exist)
--           p_items         the books and quantities, as a comma-separated
--                           list of ISBN:quantity pairs, e.g.
--                           '9780547951973:2, 9780441478125:1'
--                           (a pair without ":quantity" means 1 copy)
-- Output:   OUT p_order_id  the new order's ID (NULL if it failed)
-- Behavior: Checks the customer exists and the list is not empty, creates
--           the order (dated today), then loops through the list: for each
--           pair it checks the book is in inventory, the quantity is a
--           whole number of at least 1, and the book isn't listed twice,
--           then adds the line item. Each line item fires
--           trg_order_details_before_insert, which takes the copies out of
--           stock or rejects the sale if there aren't enough. Everything
--           runs in one transaction: if ANY book fails, the whole order is
--           rolled back -- no partial or empty orders.
-- Usage:    CALL sp_add_order(1, '9780547951973:2, 9780441478125:1', @new_order);
--           SELECT @new_order;
-- =====================================================================
CREATE PROCEDURE sp_add_order(
    IN  p_customer_id INT,
    IN  p_items       VARCHAR(1000),
    OUT p_order_id    INT
)
BEGIN
    DECLARE v_rest    VARCHAR(1000);   -- part of the list not yet processed
    DECLARE v_item    VARCHAR(100);    -- one "ISBN:quantity" pair
    DECLARE v_isbn    VARCHAR(13);
    DECLARE v_qty_txt VARCHAR(20);

    -- If anything below fails, undo every change and pass the error on
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_order_id = NULL;
        RESIGNAL;
    END;

    -- ---- validate the order as a whole ----
    IF (SELECT COUNT(*) FROM customers WHERE customer_id = p_customer_id) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'An order needs an existing customer.';
    END IF;
    IF p_items IS NULL OR TRIM(p_items) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'An order needs at least one book.';
    END IF;

    START TRANSACTION;

    -- the order itself
    INSERT INTO orders (customer_id, purchase_date)
    VALUES (p_customer_id, CURDATE());
    SET p_order_id = LAST_INSERT_ID();

    -- ---- loop: one line item per "ISBN:quantity" pair ----
    SET v_rest = TRIM(p_items);
    WHILE v_rest <> '' DO
        -- take the first pair off the front of the list
        SET v_item = TRIM(SUBSTRING_INDEX(v_rest, ',', 1));
        SET v_rest = IF(LOCATE(',', v_rest) > 0,
                        TRIM(SUBSTRING(v_rest, LOCATE(',', v_rest) + 1)), '');

        -- split it into ISBN and quantity (no ":quantity" means 1)
        SET v_isbn    = TRIM(SUBSTRING_INDEX(v_item, ':', 1));
        SET v_qty_txt = IF(LOCATE(':', v_item) > 0,
                           TRIM(SUBSTRING_INDEX(v_item, ':', -1)), '1');

        IF (SELECT COUNT(*) FROM inventory WHERE isbn = v_isbn) = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Every book in an order must be in inventory.';
        END IF;
        IF v_qty_txt NOT REGEXP '^[0-9]+$' OR CAST(v_qty_txt AS UNSIGNED) < 1 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Each quantity must be a whole number of at least 1.';
        END IF;
        IF (SELECT COUNT(*) FROM order_details
            WHERE order_id = p_order_id AND isbn = v_isbn) > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'A book can only be listed once per order.';
        END IF;

        -- the INSERT trigger updates stock or rejects the sale
        INSERT INTO order_details (order_id, isbn, quantity)
        VALUES (p_order_id, v_isbn, CAST(v_qty_txt AS UNSIGNED));
    END WHILE;

    COMMIT;
END$$
DELIMITER ;


-- =====================================================================
-- 6. VIEW: v_book_sales
--
-- Purpose:  The sales summary the store runs most often, saved as a view.
--           It joins inventory, publishers, authors, book_authors, genres,
--           book_genres and order_details so reports can select from one
--           "table" instead of repeating those joins every time.
-- Records:  One row per book in inventory -- every book, including books
--           that have never been ordered (those show copies_sold = 0,
--           unique_customers = 0 and revenue = 0.00). It always reflects the current data.
-- Columns:  isbn            the book's ISBN-13
--           book_name       title
--           authors         all authors, "First Last", comma-separated
--           publisher_name  publisher
--           genres          every genre the book is filed under
--           buy_price       current price a customer pays per copy
--           stock           copies currently in stock
--           average_rating  average reader rating (1.0 - 5.0)
--           review_count    number of reviews behind that rating
--           copies_sold     total copies sold across all orders
--           unique_customers number of different customers who bought it
--           revenue         copies_sold x buy_price (at the current price)
-- Notes:    Authors and genres are gathered with correlated subqueries so
--           a book with 2 authors or 2 genres is not double-counted in
--           the sales totals.
--           unique_customers uses COUNT(DISTINCT): a customer who buys the
--           same book in two separate orders is counted once, not twice.
--           Joining orders does not change copies_sold or revenue, since
--           every order line belongs to exactly one order.
-- Usage:    SELECT * FROM v_book_sales ORDER BY revenue DESC;
-- =====================================================================
CREATE OR REPLACE VIEW v_book_sales AS
SELECT i.isbn,
       i.book_name,
       (SELECT GROUP_CONCAT(CONCAT(a.first_name, ' ', a.last_name)
                            ORDER BY a.last_name SEPARATOR ', ')
        FROM book_authors ba
        JOIN authors a ON a.author_id = ba.author_id
        WHERE ba.isbn = i.isbn)                         AS authors,
       p.publisher_name,
       (SELECT GROUP_CONCAT(g.genre_name ORDER BY g.genre_name SEPARATOR ', ')
        FROM book_genres bg
        JOIN genres g ON g.genre_id = bg.genre_id
        WHERE bg.isbn = i.isbn)                         AS genres,
       i.buy_price,
       i.stock,
       i.average_rating,
       i.review_count,
       COALESCE(SUM(od.quantity), 0)                    AS copies_sold,
       COUNT(DISTINCT o.customer_id)                    AS unique_customers,
       COALESCE(SUM(od.quantity), 0) * i.buy_price      AS revenue
FROM inventory i
JOIN publishers p          ON p.publisher_id = i.publisher_id
LEFT JOIN order_details od ON od.isbn        = i.isbn
LEFT JOIN orders o         ON o.order_id     = od.order_id
GROUP BY i.isbn, i.book_name, p.publisher_name, i.buy_price,
         i.stock, i.average_rating, i.review_count;


-- =====================================================================
-- DEMONSTRATIONS
-- Run these one at a time (or all together) to show each object
-- working. They pick an existing customer and the best-stocked book
-- automatically, so they work with whatever data 02a/02b
-- loaded. The demo order is removed at the end, so the data is left as
-- it was (apart from the price_history log rows).
-- =====================================================================

-- Set up: choose a customer, a book, and a new order ID for the demo
SET @demo_customer = (SELECT MIN(customer_id) FROM customers);
SET @demo_isbn     = (SELECT isbn FROM inventory ORDER BY stock DESC, isbn LIMIT 1);
SET @demo_order    = (SELECT COALESCE(MAX(order_id), 0) + 1 FROM orders);

INSERT INTO orders (order_id, customer_id, purchase_date)
VALUES (@demo_order, @demo_customer, CURDATE());


-- ---------------------------------------------------------------------
-- DEMO 1: INSERT trigger (trg_order_details_before_insert)
-- ---------------------------------------------------------------------
-- 1a. Stock BEFORE the sale
SELECT isbn, book_name, stock AS stock_before
FROM inventory WHERE isbn = @demo_isbn;

-- 1b. Sell 2 copies -> the trigger fires automatically
INSERT INTO order_details (order_id, isbn, quantity)
VALUES (@demo_order, @demo_isbn, 2);

-- 1c. Stock AFTER the sale: 2 lower, with no UPDATE written by us
SELECT isbn, book_name, stock AS stock_after
FROM inventory WHERE isbn = @demo_isbn;

-- ---------------------------------------------------------------------
-- DEMO 2: UPDATE trigger (trg_inventory_after_update)
-- ---------------------------------------------------------------------
-- 2a. Raise the demo book's price by $2.00 -> trigger logs the change
UPDATE inventory SET buy_price = buy_price + 2.00 WHERE isbn = @demo_isbn;

-- 2b. An update that does NOT change the price (stock only) -> no log row
UPDATE inventory SET stock = stock + 0 WHERE isbn = @demo_isbn;

-- 2c. Put the price back -> logged as a second change
UPDATE inventory SET buy_price = buy_price - 2.00 WHERE isbn = @demo_isbn;

-- 2d. The log shows exactly the two price changes, newest first
SELECT ph.history_id, i.book_name, ph.old_price, ph.new_price, ph.changed_at
FROM price_history ph
JOIN inventory i ON i.isbn = ph.isbn
WHERE ph.isbn = @demo_isbn
ORDER BY ph.history_id DESC;


-- ---------------------------------------------------------------------
-- DEMO 3: FUNCTION (fn_order_total)
-- ---------------------------------------------------------------------
-- 3a. Total of the demo order (2 copies x the book's price)
SELECT @demo_order AS order_id, fn_order_total(@demo_order) AS order_total;

-- 3b. Used inside a normal query: the 5 most valuable orders in the store
SELECT o.order_id,
       CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       fn_order_total(o.order_id)             AS order_total
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
ORDER BY order_total DESC
LIMIT 5;


-- ---------------------------------------------------------------------
-- DEMO 4: STORED PROCEDURE (sp_revenue_report)
-- ---------------------------------------------------------------------
-- 4a. Revenue for the last 90 days (includes the demo order from today)
CALL sp_revenue_report(CURDATE() - INTERVAL 90 DAY, CURDATE(), @revenue);
SELECT CAST(@revenue AS DECIMAL(10, 2)) AS total_revenue_last_90_days;

-- 4b. Revenue for all time
CALL sp_revenue_report('1900-01-01', CURDATE(), @all_time);
SELECT CAST(@all_time AS DECIMAL(10, 2)) AS total_revenue_all_time;

-- ---------------------------------------------------------------------
-- DEMO 5: DELETE trigger (trg_order_details_after_delete)
-- ---------------------------------------------------------------------
-- 5a. Stock before the return (still 2 lower from Demo 1)
SELECT isbn, book_name, stock AS stock_before_return
FROM inventory WHERE isbn = @demo_isbn;

-- 5b. Customer returns the books: delete the line item -> trigger fires
DELETE FROM order_details
WHERE order_id = @demo_order AND isbn = @demo_isbn;

-- 5c. Stock is back to where it started before Demo 1
SELECT isbn, book_name, stock AS stock_after_return
FROM inventory WHERE isbn = @demo_isbn;


-- ---------------------------------------------------------------------
-- DEMO 6: VIEW (v_book_sales)
-- ---------------------------------------------------------------------
-- 6a. Top 10 best-selling books, read straight from the view.
--     unique_customers (COUNT DISTINCT) can be lower than the number of
--     orders: e.g. one customer bought the same book in two orders.
SELECT book_name, authors, genres, copies_sold, unique_customers, revenue, stock
FROM v_book_sales
ORDER BY copies_sold DESC, revenue DESC
LIMIT 10;

-- 6b. The view works like a table in other queries: books that are
--     sold out but have sold before (candidates to reorder)
SELECT book_name, authors, copies_sold
FROM v_book_sales
WHERE stock = 0 AND copies_sold > 0
ORDER BY copies_sold DESC;


-- ---------------------------------------------------------------------
-- DEMO 7: STORED PROCEDURE (sp_add_order)
-- ---------------------------------------------------------------------
-- 7a. Pick a second book for the order and look at both books' stock
SET @second_isbn = (SELECT isbn FROM inventory
                    WHERE isbn <> @demo_isbn AND stock >= 5
                    ORDER BY isbn LIMIT 1);
SELECT isbn, book_name, stock AS stock_before
FROM inventory WHERE isbn IN (@demo_isbn, @second_isbn);

-- 7b. One call places an order for 2 copies of one book and 1 of another;
--     the procedure loops over the list and the INSERT trigger takes each
--     book's copies out of stock
SET @items = CONCAT(@demo_isbn, ':2, ', @second_isbn, ':1');
CALL sp_add_order(@demo_customer, @items, @new_order);

-- 7c. The new order's lines, its total (fn_order_total), and lower stock
SELECT od.order_id, i.book_name, od.quantity
FROM order_details od JOIN inventory i ON i.isbn = od.isbn
WHERE od.order_id = @new_order;
SELECT @new_order AS order_id, fn_order_total(@new_order) AS order_total;
SELECT isbn, book_name, stock AS stock_after
FROM inventory WHERE isbn IN (@demo_isbn, @second_isbn);

-- 7d. Cancel the demo order so the data is left as it was: deleting the
--     line items fires the DELETE trigger, which puts the copies back
DELETE FROM order_details WHERE order_id = @new_order;
DELETE FROM orders        WHERE order_id = @new_order;


-- ---------------------------------------------------------------------
-- Clean-up: remove the now-empty demo order
-- ---------------------------------------------------------------------
DELETE FROM orders WHERE order_id = @demo_order;


-- =====================================================================
-- DEMO 8: RULES THAT REJECT BAD INPUT
-- These three statements are SUPPOSED to fail -- the error message is the
-- demonstration. They are last on purpose: everything above has already
-- run and cleaned up, and a failed statement changes nothing, so the data
-- is safe even if your SQL tool stops at the first error. (If it stops at
-- 8a, run 8b and 8c on their own to see the other messages; 8c uses
-- @low_isbn and @low_stock from 8a, so run 8a's SET lines first.)
-- =====================================================================

-- 8a. INSERT trigger blocks overselling. Try to add one more copy than we
--     have of the lowest-stocked book to an existing order.
--     EXPECTED RESULT: error "Not enough copies in stock to fill this order."
--     and nothing is inserted.
SET @some_order = (SELECT MIN(order_id) FROM orders);
SET @low_isbn   = (SELECT isbn FROM inventory
                   WHERE isbn NOT IN (SELECT isbn FROM order_details
                                      WHERE order_id = @some_order)
                   ORDER BY stock, isbn LIMIT 1);
SET @low_stock  = (SELECT stock FROM inventory WHERE isbn = @low_isbn);
INSERT INTO order_details (order_id, isbn, quantity)
VALUES (@some_order, @low_isbn, @low_stock + 1);

-- 8b. The revenue procedure rejects a date range that runs backwards.
--     EXPECTED RESULT: error "Start date must be on or before end date."
CALL sp_revenue_report('2026-12-31', '2026-01-01', @bad);

-- 8c. sp_add_order is all-or-nothing: the first book is fine, but the
--     second is ordered in a quantity larger than its stock, so the
--     whole order is rolled back and nothing is added.
--     EXPECTED RESULT: error "Not enough copies in stock to fill this order."
SET @fine_isbn = (SELECT isbn FROM inventory WHERE stock >= 1 ORDER BY isbn LIMIT 1);
SET @items     = CONCAT(@fine_isbn, ':1, ', @low_isbn, ':', @low_stock + 1);
CALL sp_add_order((SELECT MIN(customer_id) FROM customers), @items, @bad_order);
