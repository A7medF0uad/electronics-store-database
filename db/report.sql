USE electronicsDB;

-- Q1: Show every order item with the customer's name, product name, cashier's name, and branch.
SELECT o.order_id, CONCAT(c.fname, ' ', c.lname) AS customer, p.name AS product,
       oi.quantity, oi.unit_price, CONCAT(e.fname, ' ', e.lname) AS cashier, b.name AS branch
FROM order_items oi
INNER JOIN orders o ON oi.order_id = o.order_id
INNER JOIN customers c ON o.customer_id = c.customer_id
INNER JOIN products p ON oi.product_id = p.product_id
INNER JOIN employees e ON o.cashier_id = e.employee_id
INNER JOIN branches b ON o.branch_id = b.branch_id;

-- Q2: List all customers and their loyalty card details, including customers without a card.
SELECT c.customer_id, CONCAT(c.fname, ' ', c.lname) AS customer_name,
       lc.card_number, lc.points
FROM customers c
LEFT JOIN loyalty_cards lc ON c.customer_id = lc.customer_id;

-- Q3: List every employee alongside their manager's full name (self-join).
SELECT e.employee_id, CONCAT(e.fname, ' ', e.lname) AS employee, e.role,
       CONCAT(m.fname, ' ', m.lname) AS manager
FROM employees e
LEFT JOIN employees m ON e.manager_id = m.employee_id;

-- Q4: Show all products and total units sold in paid orders, including products never sold.
SELECT p.product_id, p.name, COALESCE(SUM(oi.quantity), 0) AS total_units_sold
FROM (order_items oi JOIN orders o ON o.order_id = oi.order_id AND o.status = 'paid')
RIGHT JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_id, p.name;

-- Q5: List all repair tickets with the customer name, product name, technician name, and status.
SELECT rt.ticket_id, CONCAT(c.fname, ' ', c.lname) AS customer, p.name AS product,
       CONCAT(e.fname, ' ', e.lname) AS technician, rt.status, rt.fee
FROM repair_tickets rt
JOIN customers c ON rt.customer_id = c.customer_id
JOIN products p ON rt.product_id = p.product_id
JOIN employees e ON rt.technician_id = e.employee_id;

-- Q6: Show all suppliers and the products they supply, and suppliers with no products.
SELECT s.supplier_id, s.name AS supplier, p.name AS product, ps.supply_price
FROM suppliers s
LEFT JOIN product_suppliers ps ON s.supplier_id = ps.supplier_id
LEFT JOIN products p ON ps.product_id = p.product_id;

-- Q7: Which customers bought a product from the 'Smartphones' category at 'Alex Smouha' and paid by card?
SELECT DISTINCT CONCAT(c.fname, ' ', c.lname) AS customer, o.order_id, o.order_date
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN branches b ON o.branch_id = b.branch_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN categories cat ON p.category_id = cat.category_id
JOIN payments pay ON o.order_id = pay.order_id
WHERE b.name = 'Alex Smouha'
  AND cat.name = 'Smartphones'
  AND pay.method = 'card';

-- Q8: Which customers placed a paid order in November 2026 and also have an open or in-progress repair?
SELECT DISTINCT c.customer_id, CONCAT(c.fname, ' ', c.lname) AS customer
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN repair_tickets rt ON c.customer_id = rt.customer_id
WHERE o.status = 'paid'
  AND o.order_date BETWEEN '2026-11-01' AND '2026-11-30 23:59:59'
  AND rt.status IN ('open', 'in_progress');

-- Q9: List products priced over 10,000 that are currently out of stock (quantity = 0) in at least one branch.
SELECT p.product_id, p.name, p.price, b.name AS branch_name
FROM products p
JOIN branch_stock bs ON p.product_id = bs.product_id
JOIN branches b ON bs.branch_id = b.branch_id
WHERE p.price > 10000 AND bs.quantity = 0;

-- Q10: Find cashiers in Cairo branches who processed more than 3 paid orders.
SELECT e.employee_id, CONCAT(e.fname, ' ', e.lname) AS cashier, COUNT(o.order_id) AS paid_orders
FROM employees e
JOIN branches b ON e.branch_id = b.branch_id
JOIN orders o ON e.employee_id = o.cashier_id
WHERE e.role = 'cashier' AND b.city = 'Cairo' AND o.status = 'paid'
GROUP BY e.employee_id, cashier
HAVING COUNT(o.order_id) > 3;

-- Q11: What is the total revenue per month from paid orders?
SELECT DATE_FORMAT(o.order_date, '%Y-%m') AS sales_month,
       COUNT(DISTINCT o.order_id) AS total_orders,
       SUM(oi.quantity * oi.unit_price) AS monthly_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status = 'paid'
GROUP BY sales_month
ORDER BY sales_month;

-- Q12: What are the total units sold and revenue per product category, counting only paid orders?
SELECT cat.name AS category,
       COALESCE(SUM(oi.quantity), 0) AS units_sold,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS revenue
FROM categories cat
LEFT JOIN products p ON cat.category_id = p.category_id
LEFT JOIN (order_items oi JOIN orders o ON o.order_id = oi.order_id AND o.status = 'paid')
       ON p.product_id = oi.product_id
GROUP BY cat.category_id, cat.name
ORDER BY revenue DESC;

-- Q13: How many orders and total sales did each branch achieve?
SELECT b.name AS branch,
       COUNT(DISTINCT o.order_id) AS total_orders,
       COALESCE(SUM(CASE WHEN o.status = 'paid' THEN oi.quantity * oi.unit_price ELSE 0 END), 0) AS paid_revenue
FROM branches b
LEFT JOIN orders o ON b.branch_id = o.branch_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY b.branch_id, b.name;

-- Q14: Which categories have sold more than 4 units in paid orders?
SELECT cat.name AS category, SUM(oi.quantity) AS units_sold
FROM categories cat
JOIN products p ON cat.category_id = p.category_id
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.status = 'paid'
GROUP BY cat.category_id, cat.name
HAVING SUM(oi.quantity) > 4;

-- Q15: What is the total repair revenue and ticket count per technician?
SELECT CONCAT(e.fname, ' ', e.lname) AS technician,
       COUNT(rt.ticket_id) AS total_tickets,
       COALESCE(SUM(rt.fee), 0) AS total_fees
FROM employees e
LEFT JOIN repair_tickets rt ON e.employee_id = rt.technician_id
WHERE e.role = 'technician'
GROUP BY e.employee_id, technician;

-- Q16: Which products are priced above their own category's average price? (Correlated subquery)
SELECT p.product_id, p.name, cat.name AS category, p.price
FROM products p
JOIN categories cat ON p.category_id = cat.category_id
WHERE p.price > (
    SELECT AVG(p2.price)
    FROM products p2
    WHERE p2.category_id = p.category_id
);

-- Q17: Which employees earn more than their branch's average salary? (Correlated subquery)
SELECT e.employee_id, CONCAT(e.fname, ' ', e.lname) AS employee, b.name AS branch, e.salary
FROM employees e
JOIN branches b ON e.branch_id = b.branch_id
WHERE e.salary > (
    SELECT AVG(e2.salary)
    FROM employees e2
    WHERE e2.branch_id = e.branch_id
);

-- Q18: What is each product's percentage share of its category's total paid revenue?
SELECT cat.name AS category, p.name AS product,
       SUM(oi.quantity * oi.unit_price) AS product_revenue,
       ROUND(100 * SUM(oi.quantity * oi.unit_price) /
             SUM(SUM(oi.quantity * oi.unit_price)) OVER (PARTITION BY cat.category_id), 2) AS pct_of_category
FROM categories cat
JOIN products p ON cat.category_id = p.category_id
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.status = 'paid'
GROUP BY cat.category_id, cat.name, p.product_id, p.name;

-- Q19: Which products have the highest stock quantity in their category across all branches?
SELECT category, product, total_stock
FROM (
    SELECT cat.name AS category, p.name AS product, SUM(bs.quantity) AS total_stock,
           RANK() OVER (
               PARTITION BY cat.category_id
               ORDER BY SUM(bs.quantity) DESC
           ) AS rnk
    FROM products p
    JOIN categories cat ON p.category_id = cat.category_id
    JOIN branch_stock bs ON p.product_id = bs.product_id
    GROUP BY cat.category_id, cat.name, p.product_id, p.name
) ranked
WHERE rnk = 1;

-- Q20: Which products are priced strictly above the cheapest product in their category? (Correlated subquery)
SELECT p.name, cat.name AS category, p.price
FROM products p
JOIN categories cat ON p.category_id = cat.category_id
WHERE p.price > (
    SELECT MIN(p2.price)
    FROM products p2
    WHERE p2.category_id = p.category_id
);

-- Q21: What is the most expensive product in each category?
SELECT category, product, price
FROM (
    SELECT cat.name AS category, p.name AS product, p.price,
           RANK() OVER (PARTITION BY cat.category_id ORDER BY p.price DESC) AS rnk
    FROM products p
    JOIN categories cat ON p.category_id = cat.category_id
) ranked
WHERE rnk = 1;

-- Q22: What is the cheapest product in each category?
SELECT category, product, price
FROM (
    SELECT cat.name AS category, p.name AS product, p.price,
           RANK() OVER (PARTITION BY cat.category_id ORDER BY p.price ASC) AS rnk
    FROM products p
    JOIN categories cat ON p.category_id = cat.category_id
) ranked
WHERE rnk = 1;

-- Q23: Who are the top 3 spending customers in each branch?
SELECT branch, customer, total_spent, branch_rank
FROM (
    SELECT b.name AS branch, CONCAT(c.fname, ' ', c.lname) AS customer,
           SUM(oi.quantity * oi.unit_price) AS total_spent,
           DENSE_RANK() OVER (PARTITION BY b.branch_id ORDER BY SUM(oi.quantity * oi.unit_price) DESC) AS branch_rank
    FROM orders o
    JOIN branches b ON o.branch_id = b.branch_id
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'paid'
    GROUP BY b.branch_id, b.name, c.customer_id, customer
) t
WHERE branch_rank <= 3;

-- Q24: Which customers have never placed an order? (LEFT JOIN ... IS NULL)
SELECT c.customer_id, c.fname, c.lname, c.email, c.join_date
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- Q25: Which products have never been sold in any order? (NOT EXISTS)
SELECT p.product_id, p.name, p.brand, p.price
FROM products p
WHERE NOT EXISTS (
    SELECT 1 FROM order_items oi WHERE oi.product_id = p.product_id
);

-- Q26: Classify every customer as Gold (60,000+), Silver (25,000+) or Bronze by total paid spending.
SELECT c.customer_id, CONCAT(c.fname, ' ', c.lname) AS customer,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS total_spent,
       CASE
           WHEN COALESCE(SUM(oi.quantity * oi.unit_price), 0) >= 60000 THEN 'Gold'
           WHEN COALESCE(SUM(oi.quantity * oi.unit_price), 0) >= 25000 THEN 'Silver'
           ELSE 'Bronze'
       END AS tier
FROM customers c
LEFT JOIN (orders o JOIN order_items oi ON oi.order_id = o.order_id AND o.status = 'paid')
       ON o.customer_id = c.customer_id
GROUP BY c.customer_id, customer
ORDER BY total_spent DESC;

-- Q27: Which products cost more than the average price of all products? (non-correlated subquery)
SELECT product_id, name, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC;

-- Q28: Which customers bought something from the category with the most units sold in paid orders? (4 levels of nesting)
SELECT c.customer_id, CONCAT(c.fname, ' ', c.lname) AS customer
FROM customers c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM orders o
    WHERE o.status = 'paid'
      AND o.order_id IN (
          SELECT oi.order_id
          FROM order_items oi
          WHERE oi.product_id IN (
              SELECT p.product_id
              FROM products p
              WHERE p.category_id = (
                  SELECT p2.category_id
                  FROM order_items oi2
                  JOIN orders o2 ON o2.order_id = oi2.order_id AND o2.status = 'paid'
                  JOIN products p2 ON p2.product_id = oi2.product_id
                  GROUP BY p2.category_id
                  ORDER BY SUM(oi2.quantity) DESC
                  LIMIT 1
              )
          )
      )
);
