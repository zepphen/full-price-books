-- =====================================================================
-- 03_queries.sql
-- Full Price Books -- Step 2: Queries demonstrating the database
--
-- Purpose:
--   Ten queries that answer real questions a bookstore manager would ask:
--   best sellers and revenue, genre and publisher performance, the full
--   catalog, author and customer activity, order history, and stock levels.
--
-- SQL features demonstrated across the set:
--   Aggregates    SUM (#1, #2, #3, #6, #10), COUNT (#2, #3, #5, #6, #9),
--                 AVG (#2, #3, #5, #9, #10), MIN / MAX (#3, #8, #10)
--   JOINs         multi-table joins in every query (#4 joins 6 tables)
--   Concatenation CONCAT of first + last names (#4, #5, #6, #7, #9),
--                 GROUP_CONCAT of authors and genres (#4)
--   DISTINCT      COUNT(DISTINCT ...) (#2, #6), GROUP_CONCAT(DISTINCT ...) (#4)
--   Subqueries    correlated (#2), derived tables (#3, #9), CTE (#10)
--   Window func.  AVG(...) OVER () for the overall average stock (#10)
--   ORDER BY      #1, #5, #6, #7, #8, #9, #10
--
-- Revenue = copies sold x buy_price (the price a customer pays per copy).
-- Every query only reads data, so this file is safe to run at any time.
-- =====================================================================

-- #1
-- Lists each book's total sales, current stock, and average rating.
-- Useful for identifying the best-selling and highest-revenue books and monitoring inventory.
SELECT i.book_name AS Book_Name, i.ISBN AS ISBN, i.buy_price AS Buy_Price,
       (CASE
            WHEN SUM(o.quantity) IS NULL THEN 0
            ELSE SUM(o.quantity)
            END * i.buy_price) AS Total_Revenue,
       CASE
           WHEN SUM(o.quantity) IS NULL THEN 0
           ELSE SUM(o.quantity)
           END AS Total_Sold, i.stock AS In_Stock, i.average_rating AS Average_Rating
FROM inventory i
         LEFT JOIN order_details o ON i.ISBN = o.ISBN
GROUP BY Book_Name, ISBN, Buy_Price, In_Stock, Average_Rating
ORDER BY Total_Revenue DESC;

-- #2
-- Lists each genre's number of books, average rating, total copies sold, and current stock.
-- Useful for comparing genre performance and identifying popular genres or inventory needs.
SELECT g.genre_id AS ID, g.genre_name AS Genre, COUNT(DISTINCT bg.ISBN) AS Number_of_Books, ROUND(AVG(i.average_rating), 2) AS Average_Book_Rating,
       CASE
           WHEN (
               SELECT SUM(o.quantity)
               FROM order_details o
                        JOIN book_genres bg2 ON o.ISBN = bg2.ISBN
               WHERE bg2.genre_id = g.genre_id
           ) IS NULL THEN 0
           ELSE (
               SELECT SUM(o.quantity)
               FROM order_details o
                        JOIN book_genres bg2 ON o.ISBN = bg2.ISBN
               WHERE bg2.genre_id = g.genre_id
           )END AS Total_Sold,CASE
                                  WHEN SUM(i.stock) IS NULL THEN 0
                                  ELSE SUM(i.stock)
           END AS In_Stock
FROM genres g
         LEFT JOIN book_genres bg ON g.genre_id = bg.genre_id
         LEFT JOIN inventory i ON bg.ISBN = i.ISBN
GROUP BY ID, Genre;

-- #3
-- Lists each publisher's number of books, average book rating, and the highest and lowest total revenue among its books that have sold (NULL if none of its books have sold yet).
-- Useful for comparing publisher performance and identifying publishers with the highest- and lowest-revenue books.
SELECT p.publisher_id AS ID, p.publisher_name AS Publisher, COUNT(i.ISBN) AS Total_books,
       CASE
           WHEN ROUND(AVG(i.average_rating), 2) IS NULL THEN 0
           ELSE ROUND(AVG(i.average_rating), 2)
           END AS Average_Rating,
       (SELECT MAX(Total_Revenue)
        FROM(
                SELECT i2.publisher_Id, (SUM(o.quantity) * i2.buy_price) AS Total_Revenue
                FROM order_details o
                         LEFT JOIN inventory i2 ON o.ISBN = i2.ISBN
                GROUP BY i2.ISBN, i2.publisher_id
            ) AS Totals
        WHERE Totals.publisher_id = p.publisher_id
       ) AS Highest_Revenue,
       (SELECT MIN(Total_Revenue)
        FROM(
                SELECT i2.publisher_Id, (SUM(o.quantity) * i2.buy_price) AS Total_Revenue
                FROM order_details o
                         LEFT JOIN inventory i2 ON o.ISBN = i2.ISBN
                GROUP BY i2.ISBN, i2.publisher_id
            ) AS Totals
        WHERE Totals.publisher_id = p.publisher_id
       ) AS Lowest_Revenue
FROM publishers p
         LEFT JOIN inventory i ON p.publisher_id = i.publisher_id
GROUP BY ID, Publisher;

-- #4
-- Lists each book with its authors, publisher, genres, price, release date, rating, reviews, and current stock.
-- Useful for viewing the complete book catalog and quickly finding information about each book.
SELECT i.ISBN AS ISBN, i.book_name AS Book_Name, GROUP_CONCAT(DISTINCT CONCAT(a.first_name, ' ', a.last_name)) AS Authors,
       p.publisher_name AS Publisher, GROUP_CONCAT(DISTINCT g.genre_name) AS Genres, i.buy_price AS Price,
       i.release_date AS Release_Date, i.average_rating AS Average_Rating, i.review_count AS Review_Count, i.stock AS Number_In_Stock
FROM inventory i
         LEFT JOIN publishers p ON i.publisher_id = p.publisher_id
         LEFT JOIN book_authors ba ON i.ISBN = ba.ISBN
         LEFT JOIN authors a ON ba.author_id = a.author_id
         LEFT JOIN book_genres bg ON i.ISBN = bg.ISBN
         LEFT JOIN genres g ON bg.genre_id  = g.genre_id
GROUP BY ISBN, Book_Name, Publisher, Price, Release_Date, Average_Rating, Review_Count, Number_In_Stock;

-- #5
-- Lists each author's number of books and average book rating.
-- Useful for comparing author productivity and the overall ratings of their books.
SELECT a.author_id AS ID, CONCAT(a.first_name, ' ', a.last_name) AS Author,
       COUNT(i.ISBN) AS Number_Of_Books, ROUND(AVG(i.average_rating), 2) AS Average_Book_Rating
FROM authors a
         LEFT JOIN book_authors ba ON a.author_id = ba.author_id
         LEFT JOIN inventory i ON ba.ISBN = i.ISBN
GROUP BY ID, Author
ORDER BY Average_Book_Rating DESC;

-- #6
-- Lists each customer with their address, birth date, signup date, total orders, and total books purchased.
-- Useful for comparing customer purchasing activity and identifying the most active customers.
SELECT c.customer_id AS ID, CONCAT(c.first_name, ' ', c.last_name) AS Customer, c.address AS Address, c.birth_date AS Birth_Date,
       c.sign_up_date AS Sign_Up_Date, COUNT(DISTINCT o.order_id) AS Orders_Placed,
       CASE
           WHEN SUM(od.quantity) IS NULL THEN 0
           ELSE SUM(od.quantity)
           END AS Books_Bought
FROM customers c
         LEFT JOIN orders o ON c.customer_id = o.customer_id
         LEFT JOIN order_details od ON  o.order_id = od.order_id
GROUP BY ID, Customer, Address, Birth_Date, Sign_Up_Date
ORDER BY Books_Bought DESC;

-- #7
-- Lists the complete order history of every customer who has ordered, including the order, purchase date, ISBN, book name, current price, and quantity.
-- Useful for reviewing individual customer purchases and tracking all books purchased by each customer.
SELECT c.customer_id AS Customer_ID, CONCAT(c.first_name, ' ', c.last_name) AS Customer, od.order_id AS Order_ID,
       o.purchase_date AS Purchase_Date, od.ISBN AS ISBN, i.book_name AS Book_Name, i.buy_price AS Price, od.quantity AS Quantity
FROM customers c
         LEFT JOIN orders o ON c.customer_id = o.customer_id
         LEFT JOIN order_details od ON  o.order_id = od.order_id
         LEFT JOIN inventory i ON od.ISBN = i.ISBN
WHERE quantity > 0
ORDER BY Customer_ID, Purchase_Date;

-- #8
-- Lists books with low stock (fewer than 5 copies) and shows the most recent date each book was purchased.
-- Useful for identifying books that may need to be restocked and reviewing their recent sales activity.
SELECT i.ISBN AS ISBN, i.book_name AS Book_Name, i.stock AS In_Stock, MAX(o.purchase_date) AS Last_Purchased
FROM inventory i
         LEFT JOIN order_details od ON i.ISBN = od.ISBN
         LEFT JOIN orders o ON od.order_id = o.order_id
WHERE stock <  5
GROUP BY ISBN, Book_Name, In_Stock
ORDER BY In_Stock ASC;

-- #9
-- Lists customers whose total number of orders is above the average number of orders per customer.
-- Useful for identifying customers with higher-than-average purchasing activity.
SELECT c.customer_id AS ID, CONCAT(c.first_name, ' ', c.last_name) AS Customer, c.address AS Address, COUNT(o.order_id) AS Total_Orders, c.sign_up_date AS Sign_Up_Date
FROM customers c
         LEFT JOIN orders  o ON c.customer_id = o.customer_id
GROUP BY ID, Customer, Address, Sign_Up_Date
HAVING Total_Orders > (SELECT AVG(Total)
                       FROM (SELECT COUNT(o.order_id) AS Total
                             FROM orders o
                                      RIGHT JOIN customers c ON o.customer_id = c.customer_id
                             GROUP BY c.customer_id
                            ) AS Totals)
ORDER BY Total_Orders DESC;

-- #10
-- Lists overstocked books that are not selling: more than 1.5 times the average stock AND either
-- never sold or not sold in the last 6 months. Shows copies sold to date and the last purchase date.
-- Useful for picking books to put on sale so stock isn't sitting on the shelf doing nothing.
WITH book_stock_summary AS (
    SELECT
        i.ISBN AS ISBN,
        i.book_name AS Book_Name,
        i.stock AS In_Stock,
        COALESCE(SUM(od.quantity), 0) AS Total_Sold,
        MAX(o.purchase_date) AS Last_Purchased,
        AVG(i.stock) OVER () AS overall_avg
    FROM inventory i
             LEFT JOIN order_details od ON i.ISBN = od.ISBN
             LEFT JOIN orders o ON od.order_id = o.order_id
    GROUP BY ISBN, Book_Name, In_Stock
)
SELECT
    ISBN,
    Book_Name,
    In_Stock,
    Total_Sold,
    Last_Purchased,
    ROUND(overall_avg, 1) AS Average_Stock
FROM book_stock_summary
WHERE In_Stock > (overall_avg * 1.5)
  AND (Last_Purchased IS NULL
       OR Last_Purchased < CURRENT_DATE - INTERVAL 6 MONTH)
ORDER BY In_Stock DESC;
