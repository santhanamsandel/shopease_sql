/* =====================================================================
   SHOPEASE SQL MASTERCLASS  —  2-HOUR TRAINING SCRIPT
   Dialect : MySQL 8.0.16+   (window functions + CHECK constraints)
   Story   : You are a new data analyst at ShopEase, an online store.
             Build the database, clean the data, answer the CEO.

   PARTS
     0  Setup
     1  DDL: CREATE, ALTER, DROP, constraints, data types   (+ data load)
     2  Aggregation & HAVING
     3  Joins: customers & orders, multi-table, unmatched, self join
     4  Functions: string, date, math
     5  Data cleaning: NULLs, CASE WHEN, duplicates, standardizing
     6  Window functions: ROW_NUMBER, RANK, LAG / LEAD
     7  KPIs: customer & revenue analysis
     8  Practice exercises (with answers)

   Revenue rule used everywhere:
     line revenue = quantity * unit_price * (1 - discount_pct/100)
     only orders with status 'Delivered' or 'Shipped' count as revenue
   ===================================================================== */


/* =====================================================================
   PART 0 — SETUP
   ===================================================================== */
DROP DATABASE IF EXISTS shopease;
CREATE DATABASE shopease;
USE shopease;


/* =====================================================================
   PART 1 — DDL: CREATE, ALTER, DROP, CONSTRAINTS, DATA TYPES
   ===================================================================== */

-- 1.1 CREATE TABLE with data types + constraints ----------------------
-- Data types used:  INT, VARCHAR(n), DECIMAL(p,s), DATE, DATETIME, ENUM
-- Constraints used: PRIMARY KEY, NOT NULL, UNIQUE, DEFAULT, CHECK, FOREIGN KEY

-- Employees (has a self-reference: manager_id -> emp_id, used for SELF JOIN)
CREATE TABLE employees (
    emp_id      INT            PRIMARY KEY,
    emp_name    VARCHAR(50)    NOT NULL,
    department  VARCHAR(30)    NOT NULL,
    manager_id  INT            NULL,
    hire_date   DATE           NOT NULL,
    salary      DECIMAL(10,2)  CHECK (salary > 0),
    CONSTRAINT fk_emp_manager FOREIGN KEY (manager_id) REFERENCES employees(emp_id)
);

-- Customers (segment column is added later with ALTER)
CREATE TABLE customers (
    customer_id  INT           AUTO_INCREMENT PRIMARY KEY,
    full_name    VARCHAR(100)  NOT NULL,
    email        VARCHAR(100)  UNIQUE,          -- UNIQUE still allows many NULLs
    phone        VARCHAR(10),
    city         VARCHAR(50),
    signup_date  DATE          NOT NULL
);

CREATE TABLE products (
    product_id    INT            PRIMARY KEY,
    product_name  VARCHAR(100)   NOT NULL,
    category      VARCHAR(50)    NOT NULL,
    unit_price    DECIMAL(10,2)  NOT NULL CHECK (unit_price >= 0),
    cost_price    DECIMAL(10,2)  NOT NULL
);

CREATE TABLE orders (
    order_id      INT       PRIMARY KEY,
    customer_id   INT       NOT NULL,
    emp_id        INT       NULL,               -- NULL = placed on website, no sales rep
    order_date    DATETIME  NOT NULL,
    status        ENUM('Delivered','Shipped','Cancelled','Returned') NOT NULL,
    payment_mode  VARCHAR(20),
    CONSTRAINT fk_order_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    CONSTRAINT fk_order_emp      FOREIGN KEY (emp_id)      REFERENCES employees(emp_id)
);
SHOW CREATE TABLE orders;
CREATE TABLE order_items (
    item_id       INT            AUTO_INCREMENT PRIMARY KEY,
    order_id      INT            NOT NULL,
    product_id    INT            NOT NULL,
    quantity      INT            NOT NULL CHECK (quantity > 0),
    unit_price    DECIMAL(10,2)  NOT NULL,      -- price at time of sale
    discount_pct  DECIMAL(5,2)   NOT NULL DEFAULT 0,
    CONSTRAINT fk_item_order   FOREIGN KEY (order_id)   REFERENCES orders(order_id),
    CONSTRAINT fk_item_product FOREIGN KEY (product_id) REFERENCES products(product_id)
);
DESCRIBE employees;
DESCRIBE Customers;
DESCRIBE products;
DESCRIBE orders;
DESCRIBE  order_items;

-- 1.2 ALTER TABLE -------------------------------------------------------
-- Business ask: "Marketing wants to tag customers by segment."
ALTER TABLE customers ADD COLUMN segment VARCHAR(20) DEFAULT 'Regular';

-- "Phone numbers will now include country code" -> widen the column
ALTER TABLE customers MODIFY COLUMN phone VARCHAR(15);

-- "Discount can never exceed 50%" -> add a named CHECK constraint
ALTER TABLE order_items ADD CONSTRAINT chk_discount CHECK (discount_pct BETWEEN 0 AND 50);

-- Rename a column, then rename it back (demo only)
ALTER TABLE products RENAME COLUMN cost_price TO purchase_price;
DESCRIBE products;
ALTER TABLE products RENAME COLUMN purchase_price TO cost_price;

-- See the result
DESCRIBE customers;

-- 1.3 DROP vs TRUNCATE vs DELETE ---------------------------------------
CREATE TABLE temp_promo (promo_code VARCHAR(10) PRIMARY KEY, pct INT);
INSERT INTO temp_promo VALUES ('DIWALI10', 10), ('NEWYEAR5', 5);
Select* from temp_promo;
DELETE FROM temp_promo WHERE promo_code = 'NEWYEAR5';  -- removes chosen rows
TRUNCATE TABLE temp_promo;                              -- removes ALL rows, keeps table
DROP TABLE temp_promo;                                  -- removes the table itself
DROP TABLE IF EXISTS temp_promo;                        -- safe re-run version

-- 1.4 Constraints in action (run one at a time; each should FAIL) ------
-- INSERT INTO products VALUES (999, 'Bad Item', 'Test', -10, 5);          -- CHECK fails
-- INSERT INTO customers (full_name, email, signup_date)
--        VALUES ('Copy Cat', 'ravi.kumar@gmail.com', '2025-01-01');       -- UNIQUE fails
-- INSERT INTO orders VALUES (9999, 500, NULL, NOW(), 'Delivered', 'UPI'); -- FOREIGN KEY fails
-- INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_pct)
--        VALUES (1001, 101, 1, 799, 80);                                  -- chk_discount fails


-- 1.5 LOAD DATA ---------------------------------------------------------
INSERT INTO employees VALUES
 (1, 'Anita Sharma',  'Management', NULL, '2019-04-01', 150000),
 (2, 'Rajesh Iyer',   'Sales',      1,    '2020-06-15',  90000),
 (3, 'Priya Nair',    'Sales',      2,    '2021-03-10',  55000),
 (4, 'Karthik Raja',  'Sales',      2,    '2022-01-20',  52000),
 (5, 'Meena Das',     'Sales',      2,    '2023-07-01',  48000),
 (6, 'Vikram Singh',  'Support',    1,    '2020-09-01',  85000),
 (7, 'Divya Menon',   'Support',    6,    '2022-11-11',  45000),
 (8, 'Arjun Patel',   'Sales',      2,    '2024-02-05',  46000);

INSERT INTO customers (customer_id, full_name, email, phone, city, signup_date) VALUES
 ( 1, 'Ravi Kumar',        'ravi.kumar@gmail.com',  '9843012345', 'Coimbatore', '2025-01-15'),
 ( 2, 'Lakshmi Narayanan', 'lakshmi.n@yahoo.com',   '9876543210', 'Chennai',    '2025-01-28'),
 ( 3, 'Suresh Babu',       NULL,                    '9123456780', 'Bengaluru',  '2025-02-10'),
 ( 4, 'Fathima Begum',     'fathima.b@gmail.com',   NULL,         'Coimbatore', '2025-02-22'),
 ( 5, 'Deepak Verma',      'deepak.v@outlook.com',  '9988776655', 'Mumbai',     '2025-03-05'),
 ( 6, 'Kavya Reddy',       'kavya.r@gmail.com',     '9001122334', 'Hyderabad',  '2025-03-18'),
 ( 7, 'Mohammed Irfan',    'irfan.m@gmail.com',     '9445566778', 'Chennai',    '2025-04-02'),
 ( 8, 'Sneha Pillai',      'sneha.p@gmail.com',     NULL,         'Kochi',      '2025-05-12'),
 ( 9, 'Arun Prakash',      'arun.p@gmail.com',      '9789012345', NULL,         '2025-06-01'),
 (10, 'Nisha Gupta',       'nisha.g@gmail.com',     '9812345670', 'Delhi',      '2025-07-19'),
 (11, 'Gopal Krishnan',    NULL,                    '9677889900', 'Madurai',    '2025-09-03'),
 (12, 'Harini Selvam',     'harini.s@gmail.com',    '9500011223', 'Coimbatore', '2025-10-25');

INSERT INTO products VALUES
 (101, 'Wireless Mouse',      'Electronics',   799.00,   450.00),
 (102, 'Mechanical Keyboard', 'Electronics',  3499.00,  2200.00),
 (103, '27-inch Monitor',     'Electronics', 15999.00, 12000.00),
 (104, 'USB-C Hub',           'Electronics',  1999.00,  1100.00),
 (105, 'Office Chair',        'Furniture',    8999.00,  6000.00),
 (106, 'Standing Desk',       'Furniture',   21999.00, 16000.00),
 (107, 'Notebook Pack',       'Stationery',    299.00,   120.00),
 (108, 'Gel Pen Set',         'Stationery',    199.00,    80.00),
 (109, 'Laptop Backpack',     'Accessories',  2499.00,  1400.00),
 (110, 'Desk Lamp',           'Furniture',    1499.00,   900.00);   -- never sold

INSERT INTO orders VALUES
 (1001,  1, 3,    '2025-01-20 10:15:00', 'Delivered', 'UPI'),
 (1002,  2, 4,    '2025-02-02 14:30:00', 'Delivered', 'Card'),
 (1003,  1, 3,    '2025-02-14 19:45:00', 'Delivered', 'UPI'),
 (1004,  3, 5,    '2025-02-25 11:00:00', 'Cancelled', 'COD'),
 (1005,  4, 3,    '2025-03-03 09:20:00', 'Delivered', 'UPI'),
 (1006,  5, 4,    '2025-03-21 16:10:00', 'Delivered', 'Card'),
 (1007,  2, 4,    '2025-04-05 12:00:00', 'Returned',  'Card'),
 (1008,  6, 8,    '2025-04-18 18:30:00', 'Delivered', 'UPI'),
 (1009,  1, 3,    '2025-05-02 20:05:00', 'Delivered', 'UPI'),
 (1010,  7, 5,    '2025-05-15 13:40:00', 'Delivered', 'COD'),
 (1011,  3, 5,    '2025-06-07 10:25:00', 'Delivered', 'UPI'),
 (1012,  8, 8,    '2025-06-20 15:15:00', 'Delivered', 'Card'),
 (1013,  5, 4,    '2025-07-04 11:50:00', 'Delivered', 'Card'),
 (1014,  9, NULL, '2025-07-22 17:35:00', 'Delivered', 'UPI'),
 (1015,  1, 3,    '2025-08-08 09:05:00', 'Delivered', 'Card'),
 (1016,  6, 8,    '2025-08-30 19:20:00', 'Cancelled', 'UPI'),
 (1017,  2, 4,    '2025-09-12 14:00:00', 'Delivered', 'UPI'),
 (1018,  7, 5,    '2025-09-28 16:45:00', 'Delivered', 'Card'),
 (1019,  4, 3,    '2025-10-10 10:10:00', 'Delivered', 'UPI'),
 (1020, 12, 8,    '2025-10-28 18:00:00', 'Delivered', 'UPI'),
 (1021,  5, 4,    '2025-11-11 11:11:00', 'Delivered', 'Card'),
 (1022,  1, 3,    '2025-11-25 20:30:00', 'Delivered', 'UPI'),
 (1023,  8, 8,    '2025-12-05 13:15:00', 'Delivered', 'COD'),
 (1024, 12, 8,    '2025-12-18 15:50:00', 'Shipped',   'UPI'),
 (1025,  3, 5,    '2025-12-28 12:20:00', 'Shipped',   'Card');

INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_pct) VALUES
 (1001,101, 2,   799, 0), (1001,107, 5,  299, 0),
 (1002,102, 1,  3499,10),
 (1003,103, 1, 15999, 5), (1003,104, 1, 1999, 0),
 (1004,105, 1,  8999, 0),
 (1005,109, 1,  2499, 0), (1005,108, 3,  199, 0),
 (1006,106, 1, 21999,10),
 (1007,102, 1,  3499, 0),
 (1008,101, 1,   799, 0), (1008,104, 2, 1999, 0),
 (1009,105, 2,  8999, 5),
 (1010,107,10,   299, 0), (1010,108,10,  199, 0),
 (1011,103, 1, 15999, 0),
 (1012,109, 2,  2499,10),
 (1013,102, 1,  3499, 0), (1013,101, 1,  799, 0),
 (1014,104, 1,  1999, 0),
 (1015,106, 1, 21999,15), (1015,105, 1, 8999,15),
 (1016,103, 1, 15999, 0),
 (1017,109, 1,  2499, 0), (1017,107, 4,  299, 0),
 (1018,101, 3,   799, 0),
 (1019,102, 1,  3499, 5), (1019,104, 1, 1999, 5),
 (1020,105, 1,  8999, 0),
 (1021,103, 2, 15999,10),
 (1022,102, 2,  3499, 0), (1022,109, 1, 2499, 0),
 (1023,107, 6,   299, 0), (1023,108, 6,  199, 0),
 (1024,106, 1, 21999, 5),
 (1025,101, 2,   799, 0);

-- Raw CRM export for the cleaning module (deliberately messy, NO constraints)
CREATE TABLE customers_raw (
    raw_id       INT,
    cust_name    VARCHAR(100),
    email        VARCHAR(100),
    phone        VARCHAR(30),
    city         VARCHAR(50),
    signup_date  VARCHAR(20),     -- stored as TEXT in mixed formats
    gender       VARCHAR(10)
);

INSERT INTO customers_raw VALUES
 (1, '  ravi kumar ',     'RAVI.KUMAR@GMAIL.COM ', '+91 98430-12345', 'coimbatore',  '15/01/2025', 'M'),
 (2, 'Lakshmi Narayanan', 'lakshmi.n@yahoo.com',   '9876543210',      ' CHENNAI',    '2025-01-28', 'f'),
 (3, 'RAVI KUMAR',        'ravi.kumar@gmail.com',  '98430 12345',     'Coimbatore ', '2025-01-15', 'Male'),
 (4, 'suresh babu',       NULL,                    '(912) 345-6780',  'Bengaluru',   '10-02-2025', NULL),
 (5, 'Fathima  Begum',    'fathima.b@gmail.com',   '',                'coimbatore',  '2025/02/22', 'F'),
 (6, 'Deepak Verma',      'deepak.v@outlook.com',  '+91-9988776655',  'MUMBAI',      '05/03/2025', 'male'),
 (7, 'deepak verma',      'DEEPAK.V@OUTLOOK.COM',  '9988776655',      'Mumbai',      '2025-03-05', 'M'),
 (8, 'Kavya Reddy',       '  kavya.r@gmail.com',   '9001122334',      'hyderabad',   NULL,         'Female');

-- Quick check: row counts
SELECT 'employees' AS tbl, COUNT(*) AS row_count FROM employees
UNION ALL SELECT 'customers',     COUNT(*) FROM customers
UNION ALL SELECT 'products',      COUNT(*) FROM products
UNION ALL SELECT 'orders',        COUNT(*) FROM orders
UNION ALL SELECT 'order_items',   COUNT(*) FROM order_items
UNION ALL SELECT 'customers_raw', COUNT(*) FROM customers_raw;


/* =====================================================================
   PART 2 — AGGREGATION & HAVING
   WHERE filters ROWS before grouping; HAVING filters GROUPS after.
   ===================================================================== */

-- 2.1 Orders by status
SELECT status, COUNT(*) AS order_count
FROM orders
GROUP BY status
ORDER BY order_count DESC;

-- 2.2 Customers with MORE THAN 2 orders  (HAVING on COUNT)
SELECT customer_id, COUNT(*) AS order_count
FROM orders
GROUP BY customer_id
HAVING COUNT(*) > 2
ORDER BY order_count DESC;

-- 2.3 WHERE + HAVING together:
-- "Among delivered orders only, which categories earned more than Rs 50,000?"
SELECT p.category,
       SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) AS revenue
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
JOIN orders   o ON o.order_id   = oi.order_id
WHERE o.status = 'Delivered'                 -- row filter
GROUP BY p.category
HAVING revenue > 50000                       -- group filter
ORDER BY revenue DESC;

-- 2.4 Payment modes used more than 5 times
SELECT payment_mode, COUNT(*) AS times_used
FROM orders
GROUP BY payment_mode
HAVING COUNT(*) > 5;


/* =====================================================================
   PART 3 — JOINS
   ===================================================================== */

-- 3.1 INNER JOIN — real-world: "Show every order with the customer name"
SELECT o.order_id, o.order_date, c.full_name, c.city, o.status
FROM orders o
INNER JOIN customers c ON c.customer_id = o.customer_id
ORDER BY o.order_date;

-- 3.2 LEFT JOIN — every customer, with order count (0 if none)
SELECT c.customer_id, c.full_name, COUNT(o.order_id) AS order_count
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
ORDER BY order_count DESC;

-- 3.3 FINDING UNMATCHED DATA ------------------------------------------
-- (a) Customers who signed up but NEVER ordered  (LEFT JOIN ... IS NULL)
SELECT c.customer_id, c.full_name, c.signup_date
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

-- (b) Products never sold  (NOT EXISTS version — same answer, often faster)
SELECT p.product_id, p.product_name
FROM products p
WHERE NOT EXISTS (SELECT 1 FROM order_items oi WHERE oi.product_id = p.product_id);

-- (c) Orders with no sales rep (website orders)
SELECT o.order_id, o.customer_id
FROM orders o
LEFT JOIN employees e ON e.emp_id = o.emp_id
WHERE e.emp_id IS NULL;

-- (d) FULL OUTER JOIN does not exist in MySQL -> LEFT JOIN UNION RIGHT JOIN
--     "Employees with no orders AND orders with no employee"
SELECT e.emp_name, o.order_id
FROM employees e LEFT JOIN orders o ON o.emp_id = e.emp_id
WHERE o.order_id IS NULL
UNION
SELECT e.emp_name, o.order_id
FROM employees e RIGHT JOIN orders o ON o.emp_id = e.emp_id
WHERE e.emp_id IS NULL;

-- 3.4 MULTI-TABLE JOIN (5 tables) — full order line report
SELECT o.order_id,
       DATE(o.order_date)                 AS order_day,
       c.full_name                        AS customer,
       p.product_name,
       p.category,
       oi.quantity,
       oi.unit_price,
       oi.discount_pct,
       ROUND(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100), 2) AS line_revenue,
       COALESCE(e.emp_name, 'Website')    AS sold_by
FROM orders o
JOIN customers   c  ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id   = o.order_id
JOIN products    p  ON p.product_id  = oi.product_id
LEFT JOIN employees e ON e.emp_id    = o.emp_id     -- LEFT: keep website orders
ORDER BY o.order_id;

-- 3.5 SELF JOIN — employee and their manager (same table twice)
SELECT e.emp_name   AS employee,
       e.department,
       m.emp_name   AS manager
FROM employees e
LEFT JOIN employees m ON m.emp_id = e.manager_id
ORDER BY manager, employee;

-- 3.6 SELF JOIN — employees earning more than their manager? (should be none)
SELECT e.emp_name, e.salary, m.emp_name AS manager, m.salary AS manager_salary
FROM employees e
JOIN employees m ON m.emp_id = e.manager_id
WHERE e.salary > m.salary;

-- 3.7 SELF JOIN — pairs of customers from the same city (referral campaign)
SELECT a.city, a.full_name AS customer_1, b.full_name AS customer_2
FROM customers a
JOIN customers b
  ON a.city = b.city
 AND a.customer_id < b.customer_id      -- avoids self-pairs and A-B / B-A repeats
ORDER BY a.city;


/* =====================================================================
   PART 4 — FUNCTIONS: STRING, DATE, MATH
   ===================================================================== */

-- 4.1 STRING functions
SELECT full_name,
       UPPER(full_name)                         AS upper_name,
       LOWER(full_name)                         AS lower_name,
       LENGTH(full_name)                        AS name_length,
       SUBSTRING_INDEX(full_name, ' ', 1)       AS first_name,
       SUBSTRING_INDEX(email, '@', -1)          AS email_domain,
       CONCAT(LEFT(phone, 2), '******', RIGHT(phone, 2)) AS masked_phone
FROM customers;

-- TRIM in action: invisible spaces break matching
SELECT cust_name,
       LENGTH(cust_name)        AS raw_len,
       LENGTH(TRIM(cust_name))  AS trimmed_len,
       CONCAT('[', TRIM(cust_name), ']') AS shown
FROM customers_raw;

-- Most popular email domains
SELECT SUBSTRING_INDEX(email, '@', -1) AS domain, COUNT(*) AS customers
FROM customers
WHERE email IS NOT NULL
GROUP BY domain
ORDER BY customers DESC;

-- 4.2 DATE functions
SELECT NOW() AS right_now, CURDATE() AS today;

SELECT order_id,
       order_date,
       DATE_FORMAT(order_date, '%d-%b-%Y')        AS indian_style,   -- 20-Jan-2025
       DATE_FORMAT(order_date, '%Y-%m')           AS year_month_key,
       DATE_FORMAT(order_date, '%h:%i %p')        AS order_time,
       YEAR(order_date)                           AS yr,
       MONTHNAME(order_date)                      AS month_name,
       QUARTER(order_date)                        AS qtr,
       DAYNAME(order_date)                        AS weekday,
       DATE_ADD(order_date, INTERVAL 7 DAY)       AS expected_delivery,
       DATEDIFF(CURDATE(), order_date)            AS days_ago
FROM orders
LIMIT 10;

-- Orders by weekday (when do people shop?)
SELECT DAYNAME(order_date) AS weekday, COUNT(*) AS orders
FROM orders
GROUP BY DAYNAME(order_date), DAYOFWEEK(order_date)
ORDER BY DAYOFWEEK(order_date);

-- Days from signup to first order
SELECT c.full_name, c.signup_date,
       MIN(DATE(o.order_date))                        AS first_order,
       DATEDIFF(MIN(o.order_date), c.signup_date)     AS days_to_first_order
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name, c.signup_date;

-- Employee tenure in years
SELECT emp_name, hire_date,
       TIMESTAMPDIFF(YEAR, hire_date, CURDATE()) AS years_of_service
FROM employees;

-- 4.3 MATH functions
SELECT product_name, unit_price, cost_price,
       unit_price - cost_price                                   AS profit_per_unit,
       ROUND((unit_price - cost_price) / unit_price * 100, 1)    AS margin_pct,
       ROUND(unit_price * 1.18, 2)                               AS price_with_18pct_gst,
       CEIL(unit_price / 1000) * 1000                            AS rounded_up_to_1000,
       FLOOR(unit_price / 3)                                     AS emi_3_months_floor,
       TRUNCATE(unit_price / 7, 1)                               AS truncate_demo
FROM products;

SELECT ABS(-250)   AS abs_val,
       MOD(17, 5)  AS remainder,
       POWER(2, 10) AS power_val,
       SQRT(144)   AS sqrt_val;

-- Even / odd order IDs with MOD (e.g. A/B test split)
SELECT order_id, IF(MOD(order_id, 2) = 0, 'Group A', 'Group B') AS ab_group
FROM orders
LIMIT 6;


/* =====================================================================
   PART 5 — DATA CLEANING
   ===================================================================== */

-- 5.1 HANDLING NULLs ---------------------------------------------------
Desc customers_raw;
-- NULL is "unknown": = NULL never works, use IS NULL
-- Which customers have not provided their email address?
SELECT customer_id, full_name FROM customers WHERE email IS NULL;

-- COALESCE returns the first non-NULL value
select*from customers;
SELECT customer_id,
       full_name,
       COALESCE(email, 'not provided')       AS email,
       COALESCE(phone, 'not provided')       AS phone,
       COALESCE(city,  'Unknown')            AS city,
       COALESCE(email, phone, 'no contact')  AS best_contact
FROM customers;

-- NULLs and aggregates: COUNT(*) counts rows, COUNT(col) skips NULLs
SELECT COUNT(*) AS all_customers, COUNT(email) AS with_email, COUNT(phone) AS with_phone
FROM customers;

-- NULLIF prevents divide-by-zero
SELECT 100 / NULLIF(0, 0) AS safe_division;   -- returns NULL instead of error

-- 5.2 CASE WHEN --------------------------------------------------------
-- Order size buckets
SELECT o.order_id,
       SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) AS order_value,
       CASE
           WHEN SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) >= 20000 THEN 'High'
           WHEN SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) >=  5000 THEN 'Medium'
           ELSE 'Low'
       END AS order_bucket
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id;

-- Conditional aggregation: pivot status counts into columns
SELECT QUARTER(order_date)                                    AS qtr,
       COUNT(*)                                               AS total_orders,
       SUM(CASE WHEN status = 'Delivered' THEN 1 ELSE 0 END)  AS delivered,
       SUM(CASE WHEN status = 'Shipped'   THEN 1 ELSE 0 END)  AS shipped,
       SUM(CASE WHEN status = 'Cancelled' THEN 1 ELSE 0 END)  AS cancelled,
       SUM(CASE WHEN status = 'Returned'  THEN 1 ELSE 0 END)  AS returned
FROM orders
GROUP BY QUARTER(order_date)
ORDER BY qtr;

-- 5.3 FINDING & REMOVING DUPLICATES -----------------------------------
-- (a) DISTINCT: unique values only
SELECT DISTINCT city FROM customers;

-- (b) Find duplicate customers in the raw export (after normalising email)
SELECT LOWER(TRIM(email)) AS clean_email, COUNT(*) AS copies
FROM customers_raw
WHERE email IS NOT NULL
GROUP BY clean_email
HAVING COUNT(*) > 1;

-- (c) ROW_NUMBER to flag duplicates (keep row 1, the earliest raw_id)
SELECT raw_id, cust_name, email,
       ROW_NUMBER() OVER (PARTITION BY LOWER(TRIM(email)) ORDER BY raw_id) AS rn
FROM customers_raw
WHERE email IS NOT NULL;

-- 5.4 STANDARDIZING FORMATS + DEDUPE -> build a clean table -----------
DROP TABLE IF EXISTS customers_clean;

CREATE TABLE customers_clean AS
WITH step1 AS (
    SELECT raw_id,
           REGEXP_REPLACE(TRIM(cust_name), ' +', ' ')             AS name_1space,
           NULLIF(LOWER(TRIM(email)), '')                         AS email_clean,
           NULLIF(RIGHT(REGEXP_REPLACE(phone, '[^0-9]', ''), 10), '') AS phone_clean,
           CONCAT(UPPER(LEFT(TRIM(city), 1)), LOWER(SUBSTRING(TRIM(city), 2))) AS city_clean,
           CASE
             WHEN signup_date REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN STR_TO_DATE(signup_date, '%Y-%m-%d')
             WHEN signup_date REGEXP '^[0-9]{4}/[0-9]{2}/[0-9]{2}$' THEN STR_TO_DATE(signup_date, '%Y/%m/%d')
             WHEN signup_date REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$' THEN STR_TO_DATE(signup_date, '%d/%m/%Y')
             WHEN signup_date REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$' THEN STR_TO_DATE(signup_date, '%d-%m-%Y')
           END                                                    AS signup_date_clean,
           CASE UPPER(LEFT(TRIM(gender), 1))
             WHEN 'M' THEN 'Male'
             WHEN 'F' THEN 'Female'
             ELSE 'Unknown'
           END                                                    AS gender_clean
    FROM customers_raw
),
step2 AS (
    SELECT *,
           -- Proper Case for "first last"
           CONCAT(UPPER(LEFT(SUBSTRING_INDEX(name_1space, ' ', 1), 1)),
                  LOWER(SUBSTRING(SUBSTRING_INDEX(name_1space, ' ', 1), 2)),
                  ' ',
                  UPPER(LEFT(SUBSTRING_INDEX(name_1space, ' ', -1), 1)),
                  LOWER(SUBSTRING(SUBSTRING_INDEX(name_1space, ' ', -1), 2))) AS full_name,
           ROW_NUMBER() OVER (
               PARTITION BY COALESCE(email_clean, phone_clean)   -- same person = same email (or phone)
               ORDER BY raw_id) AS rn
    FROM step1
)
SELECT raw_id, full_name, email_clean AS email, phone_clean AS phone,
       city_clean AS city, signup_date_clean AS signup_date, gender_clean AS gender
FROM step2
WHERE rn = 1;            -- keep only the first copy of each person

-- Before vs after
SELECT * FROM customers_raw ORDER BY raw_id;
SELECT * FROM customers_clean ORDER BY raw_id;



/* =====================================================================
   PART 6 — WINDOW FUNCTIONS
   Aggregate WITHOUT collapsing rows:  func() OVER (PARTITION BY .. ORDER BY ..)
   ===================================================================== */

CREATE DATABASE IF NOT EXISTS window_functions_lab;
USE window_functions_lab;

-- 2. Recreate sample table (safe to run again)
DROP TABLE IF EXISTS sales;

CREATE TABLE sales (
    sale_id INT PRIMARY KEY,
    employee VARCHAR(30) NOT NULL,
    department VARCHAR(30) NOT NULL,
    sale_date DATE NOT NULL,
    amount DECIMAL(10,2) NOT NULL
);

-- 3. Insert sample data
INSERT INTO sales (sale_id, employee, department, sale_date, amount) VALUES
(1, 'Arun',   'Electronics', '2026-01-05', 50000),
(2, 'Bala',   'Electronics', '2026-01-08', 40000),
(3, 'Charan', 'Electronics', '2026-01-12', 40000),
(4, 'Arun',   'Electronics', '2026-02-05', 60000),
(5, 'Bala',   'Electronics', '2026-02-09', 30000),
(6, 'Charan', 'Electronics', '2026-02-15', 45000),
(7, 'David',  'Furniture',   '2026-01-10', 25000),
(8, 'David',  'Furniture',   '2026-02-11', 35000),
(9, 'Esha',   'Furniture',   '2026-01-14', 35000),
(10,'Esha',   'Furniture',   '2026-02-18', 45000);

-- View the sample data
SELECT * FROM sales ORDER BY sale_date, sale_id;

-- ============================================================
-- A. ROW_NUMBER()
-- Gives each row a unique sequential number.
-- Tie-breaker sale_id makes the order deterministic.
-- ============================================================
SELECT
    employee,
    department,
    amount,
    ROW_NUMBER() OVER (
        ORDER BY amount DESC, sale_id
    ) AS row_num
FROM sales;

-- ============================================================
-- B. RANK()
-- Equal values receive the same rank; following ranks are skipped.
-- ============================================================
SELECT
    employee,
    amount,
    RANK() OVER (
        ORDER BY amount DESC
    ) AS sales_rank
FROM sales;

-- ============================================================
-- C. DENSE_RANK()
-- Equal values receive the same rank; no rank numbers are skipped.
-- ============================================================
SELECT
    employee,
    amount,
    DENSE_RANK() OVER (
        ORDER BY amount DESC
    ) AS dense_sales_rank
FROM sales;

-- ============================================================
-- D. PARTITION BY
-- Starts ranking again within each department.
-- ============================================================
SELECT
    employee,
    department,
    amount,
    RANK() OVER (
        PARTITION BY department
        ORDER BY amount DESC
    ) AS department_rank
FROM sales;

-- ============================================================
-- E. LAG()
-- Gets the previous sale for each employee, ordered by date.
-- ============================================================
SELECT
    employee,
    sale_date,
    amount,
    LAG(amount) OVER (
        PARTITION BY employee
        ORDER BY sale_date, sale_id
    ) AS previous_sale
FROM sales;

-- ============================================================
-- F. LEAD()
-- Gets the next sale for each employee, ordered by date.
-- Note: LEAD reads the next existing row; it does not forecast.
-- ============================================================
SELECT
    employee,
    sale_date,
    amount,
    LEAD(amount) OVER (
        PARTITION BY employee
        ORDER BY sale_date, sale_id
    ) AS next_sale
FROM sales;

-- ============================================================
-- G. TOP 2 SALES RECORDS IN EACH DEPARTMENT
-- ROW_NUMBER ensures no more than two rows per department.
-- ============================================================
WITH ranked_sales AS (
    SELECT
        sale_id,
        employee,
        department,
        amount,
        ROW_NUMBER() OVER (
            PARTITION BY department
            ORDER BY amount DESC, sale_id
        ) AS rn
    FROM sales
)
SELECT
    sale_id, employee, department, amount, rn
FROM ranked_sales
WHERE rn <= 2
ORDER BY department, rn;

-- ============================================================
-- H. TOP 2 DISTINCT SALES LEVELS IN EACH DEPARTMENT
-- DENSE_RANK keeps ties and returns the top two distinct values.
-- ============================================================
WITH ranked_sales AS (
    SELECT
        sale_id,
        employee,
        department,
        amount,
        DENSE_RANK() OVER (
            PARTITION BY department
            ORDER BY amount DESC
        ) AS sales_level
    FROM sales
)
SELECT
    sale_id, employee, department, amount, sales_level
FROM ranked_sales
WHERE sales_level <= 2
ORDER BY department, sales_level, employee;

-- ============================================================
-- I. MONTHLY SALES TREND USING LAG()
-- Aggregate sales by month, then compare each month with prior month.
-- ============================================================
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(sale_date, '%Y-%m') AS sales_month,
        SUM(amount) AS total_sales
    FROM sales
    GROUP BY DATE_FORMAT(sale_date, '%Y-%m')
),
monthly_comparison AS (
    SELECT
        sales_month,
        total_sales,
        LAG(total_sales) OVER (
            ORDER BY sales_month
        ) AS previous_month_sales
    FROM monthly_sales
)
SELECT
    sales_month,
    total_sales,
    previous_month_sales,
    total_sales - previous_month_sales AS sales_difference
FROM monthly_comparison
ORDER BY sales_month;

-- ============================================================
-- J. MONTH-OVER-MONTH PERCENTAGE CHANGE
-- NULLIF prevents division by zero.
-- ============================================================
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(sale_date, '%Y-%m') AS sales_month,
        SUM(amount) AS total_sales
    FROM sales
    GROUP BY DATE_FORMAT(sale_date, '%Y-%m')
),
monthly_comparison AS (
    SELECT
        sales_month,
        total_sales,
        LAG(total_sales) OVER (
            ORDER BY sales_month
        ) AS previous_month_sales
    FROM monthly_sales
)
SELECT
    sales_month,
    total_sales,
    previous_month_sales,
    ROUND(
        (total_sales - previous_month_sales)
        / NULLIF(previous_month_sales, 0) * 100,
        2
    ) AS growth_percentage
FROM monthly_comparison
ORDER BY sales_month;

-- ============================================================
-- K. RUNNING TOTAL (additional useful window function example)
-- ============================================================
SELECT
    sale_date,
    sale_id,
    employee,
    amount,
    SUM(amount) OVER (
        ORDER BY sale_date, sale_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_total
FROM sales;

-- ============================================================
-- END OF PRACTICE FILE
-- Suggested student task:
-- 1. Change Top 2 to Top 3.
-- 2. Replace RANK() with DENSE_RANK() and compare results.
-- 3. Add another department and insert more sales.
-- 4. Calculate each employee's total sales, then rank employees
--    within each department.
-- ============================================================

/* =====================================================================
   PART 7 — KPI CREATION: CUSTOMER & REVENUE ANALYSIS
   Fixed reference date '2025-12-31' keeps results reproducible.
   In production replace it with CURDATE().
   ===================================================================== */

-- 7.1 Executive KPI dashboard (one row)
SELECT
    COUNT(*)                                                         AS total_orders,
    SUM(status IN ('Delivered','Shipped'))                           AS valid_orders,
    ROUND(SUM(CASE WHEN status IN ('Delivered','Shipped') THEN revenue END), 2) AS total_revenue,
    ROUND(AVG(CASE WHEN status IN ('Delivered','Shipped') THEN revenue END), 2) AS avg_order_value,
    COUNT(DISTINCT customer_id)                                      AS ordering_customers,
    ROUND(SUM(status = 'Cancelled') / COUNT(*) * 100, 1)             AS cancel_rate_pct,
    ROUND(SUM(status = 'Returned')  / COUNT(*) * 100, 1)             AS return_rate_pct,
    ROUND( (SUM(CASE WHEN status IN ('Delivered','Shipped') THEN revenue END)
          - SUM(CASE WHEN status IN ('Delivered','Shipped') THEN cost END))
          / SUM(CASE WHEN status IN ('Delivered','Shipped') THEN revenue END) * 100, 1) AS gross_margin_pct
FROM v_order_revenue;

-- 7.2 Revenue by category with % share of total
SELECT p.category,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)), 2) AS revenue,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) * 100
             / SUM(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100))) OVER (), 1) AS pct_share
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
JOIN orders   o ON o.order_id   = oi.order_id
WHERE o.status IN ('Delivered', 'Shipped')
GROUP BY p.category
ORDER BY revenue DESC;

-- 7.3 Quarterly revenue
SELECT YEAR(order_date)    AS yr,
       QUARTER(order_date) AS qtr,
       COUNT(*)            AS orders,
       ROUND(SUM(revenue), 2) AS revenue
FROM v_order_revenue
WHERE status IN ('Delivered', 'Shipped')
GROUP BY YEAR(order_date), QUARTER(order_date)
ORDER BY yr, qtr;

-- 7.4 Customer lifetime value (CLV) + top 5 customers
SELECT c.customer_id, c.full_name, c.city,
       COUNT(v.order_id)            AS orders,
       ROUND(SUM(v.revenue), 2)     AS lifetime_value,
       ROUND(AVG(v.revenue), 2)     AS avg_order_value,
       DENSE_RANK() OVER (ORDER BY SUM(v.revenue) DESC) AS clv_rank
FROM customers c
JOIN v_order_revenue v ON v.customer_id = c.customer_id
WHERE v.status IN ('Delivered', 'Shipped')
GROUP BY c.customer_id, c.full_name, c.city
ORDER BY lifetime_value DESC
LIMIT 5;

-- 7.5 Repeat-customer rate
WITH per_cust AS (
    SELECT customer_id, COUNT(*) AS orders
    FROM orders
    WHERE status IN ('Delivered', 'Shipped')
    GROUP BY customer_id
)
SELECT COUNT(*)                                       AS buying_customers,
       SUM(orders > 1)                                AS repeat_customers,
       ROUND(SUM(orders > 1) / COUNT(*) * 100, 1)     AS repeat_rate_pct
FROM per_cust;

-- 7.6 RFM-style customer segmentation (Recency, Frequency, Monetary)
WITH rfm AS (
    SELECT c.customer_id, c.full_name,
           DATEDIFF('2025-12-31', MAX(v.order_date)) AS recency_days,
           COUNT(v.order_id)                         AS frequency,
           COALESCE(SUM(v.revenue), 0)               AS monetary
    FROM customers c
    LEFT JOIN v_order_revenue v
           ON v.customer_id = c.customer_id
          AND v.status IN ('Delivered', 'Shipped')
    GROUP BY c.customer_id, c.full_name
)
SELECT customer_id, full_name, recency_days, frequency, ROUND(monetary, 2) AS monetary,
       CASE
           WHEN frequency = 0                         THEN 'Never Purchased'
           WHEN frequency >= 4 AND monetary >= 50000  THEN 'Champion'
           WHEN frequency >= 2 AND recency_days <= 90 THEN 'Loyal'
           WHEN recency_days > 150                    THEN 'At Risk'
           ELSE 'Potential'
       END AS segment
FROM rfm
ORDER BY monetary DESC;

-- 7.7 Write the segment back to the customers table (UPDATE with JOIN)
UPDATE customers c
JOIN (
    SELECT customer_id, SUM(revenue) AS monetary, COUNT(*) AS frequency
    FROM v_order_revenue
    WHERE status IN ('Delivered', 'Shipped')
    GROUP BY customer_id
) s ON s.customer_id = c.customer_id
SET c.segment = CASE
                  WHEN s.frequency >= 4 AND s.monetary >= 50000 THEN 'Champion'
                  WHEN s.monetary >= 20000                      THEN 'Premium'
                  ELSE 'Regular'
                END;

SELECT segment, COUNT(*) AS customers FROM customers GROUP BY segment;

-- 7.8 Sales rep performance + share of team revenue
SELECT COALESCE(e.emp_name, 'Website') AS sales_rep,
       COUNT(v.order_id)               AS orders,
       ROUND(SUM(v.revenue), 2)        AS revenue,
       ROUND(SUM(v.revenue) * 100 / SUM(SUM(v.revenue)) OVER (), 1) AS pct_of_total,
       RANK() OVER (ORDER BY SUM(v.revenue) DESC) AS rep_rank
FROM v_order_revenue v
LEFT JOIN employees e ON e.emp_id = v.emp_id
WHERE v.status IN ('Delivered', 'Shipped')
GROUP BY e.emp_name
ORDER BY revenue DESC;

-- 7.9 Revenue by city (COALESCE for unknown city)
SELECT COALESCE(c.city, 'Unknown') AS city,
       COUNT(DISTINCT c.customer_id) AS customers,
       ROUND(SUM(v.revenue), 2)      AS revenue
FROM v_order_revenue v
JOIN customers c ON c.customer_id = v.customer_id
WHERE v.status IN ('Delivered', 'Shipped')
GROUP BY COALESCE(c.city, 'Unknown')
ORDER BY revenue DESC;

-- 7.10 Payment mode mix
SELECT payment_mode,
       COUNT(*) AS orders,
       ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER (), 1) AS pct_orders
FROM orders
GROUP BY payment_mode
ORDER BY orders DESC;


/* =====================================================================
   PART 8 — PRACTICE EXERCISES  (answers below each question)
   ===================================================================== */

-- Q1. List customers whose email domain is gmail.com, names in UPPER case.
SELECT UPPER(full_name) AS name, email
FROM customers
WHERE SUBSTRING_INDEX(email, '@', -1) = 'gmail.com';

-- Q2. Which products sold more than 5 units in total? (HAVING)
SELECT p.product_name, SUM(oi.quantity) AS units
FROM order_items oi JOIN products p ON p.product_id = oi.product_id
GROUP BY p.product_name
HAVING SUM(oi.quantity) > 5;

-- Q3. Show each employee and how many people report to them (self join).
SELECT m.emp_name AS manager, COUNT(e.emp_id) AS direct_reports
FROM employees m
LEFT JOIN employees e ON e.manager_id = m.emp_id
GROUP BY m.emp_id, m.emp_name
HAVING COUNT(e.emp_id) > 0;

-- Q4. Customers in Coimbatore who did NOT order in Q3 2025 (Jul-Sep) -> win-back list.
SELECT c.full_name
FROM customers c
WHERE c.city = 'Coimbatore'
  AND NOT EXISTS (SELECT 1 FROM orders o
                  WHERE o.customer_id = c.customer_id
                    AND o.order_date >= '2025-07-01' AND o.order_date < '2025-10-01');

-- Q5. Each customer's first-ever order and its value (ROW_NUMBER).
WITH f AS (
    SELECT v.*, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date) AS rn
    FROM v_order_revenue v
)
SELECT customer_id, order_id, DATE(order_date) AS first_order, revenue
FROM f WHERE rn = 1;

-- Q6. Category with the highest average discount given.
SELECT p.category, ROUND(AVG(oi.discount_pct), 2) AS avg_discount
FROM order_items oi JOIN products p ON p.product_id = oi.product_id
GROUP BY p.category
ORDER BY avg_discount DESC
LIMIT 1;

-- =====================================================================
-- END OF SCRIPT
-- =====================================================================
