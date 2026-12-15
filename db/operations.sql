USE electronicsDB;

-- =========================================================
-- OPERATION 1: Place a new order
-- =========================================================
-- Before
SELECT * FROM orders ORDER BY order_id DESC LIMIT 3;
SELECT * FROM branch_stock WHERE branch_id = 1 AND product_id = 1;
SELECT * FROM loyalty_cards WHERE customer_id = 1;

-- Operation
START TRANSACTION;

SELECT quantity INTO @stock_qty
FROM branch_stock
WHERE branch_id = 1 AND product_id = 1
FOR UPDATE;

INSERT INTO orders (order_id ,customer_id, cashier_id, branch_id, status)
VALUES (49, 1, 6, 1, 'pending');

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (49, 1, 2, 14500.00);

UPDATE branch_stock
SET quantity = quantity - 2
WHERE branch_id = 1 AND product_id = 1;

UPDATE loyalty_cards
SET points = points + 290
WHERE customer_id = 1;

COMMIT;

-- After
SELECT * FROM orders WHERE order_id = 49;
SELECT * FROM order_items WHERE order_id = 49;
SELECT * FROM branch_stock WHERE branch_id = 1 AND product_id = 1;
SELECT * FROM loyalty_cards WHERE customer_id = 1;

-- =========================================================
-- OPERATION 2: Pay for an order
-- =========================================================
-- Before
SELECT * FROM orders WHERE order_id = 40;
SELECT * FROM payments WHERE order_id = 40;

-- Operation
START TRANSACTION;

INSERT INTO payments (order_id, amount, method)
VALUES (40, 9500.00, 'card');

SELECT COALESCE(SUM(amount), 0) INTO @total_paid
FROM payments WHERE order_id = 40;

SELECT COALESCE(SUM(quantity * unit_price), 0) INTO @order_total
FROM order_items WHERE order_id = 40;

UPDATE orders
SET status = IF(@total_paid >= @order_total, 'paid', 'pending')
WHERE order_id = 40;

COMMIT;

-- After
SELECT * FROM orders WHERE order_id = 40;
SELECT * FROM payments WHERE order_id = 40;

-- =========================================================
-- OPERATION 3: Cancel an order and return its stock
-- =========================================================
-- Before
SELECT * FROM orders WHERE order_id = 41;
SELECT * FROM branch_stock WHERE branch_id = 4 AND product_id = 1;

-- operation
START TRANSACTION;

UPDATE branch_stock bs
JOIN order_items oi ON bs.product_id = oi.product_id
JOIN orders o ON o.order_id = oi.order_id
SET bs.quantity = bs.quantity + oi.quantity
WHERE o.order_id = 41 AND bs.branch_id = o.branch_id;

UPDATE orders
SET status = 'cancelled'
WHERE order_id = 41;

COMMIT;

-- After
SELECT * FROM orders WHERE order_id = 41;
SELECT * FROM branch_stock WHERE branch_id = 4 AND product_id = 1;

-- =========================================================
-- OPERATION 4: Open a repair ticket
-- =========================================================
-- Before
SELECT * FROM repair_tickets WHERE technician_id = 14;

-- operation
INSERT INTO repair_tickets (customer_id, product_id, technician_id, issue_description, status)
VALUES (4, 7, 14, 'Screen flickers when plugged in', 'open');

-- After
SELECT * FROM repair_tickets WHERE technician_id = 14;

-- =========================================================
-- OPERATION 5: Complete a repair ticket
-- =========================================================
-- Before
SELECT * FROM repair_tickets WHERE ticket_id = 11;

-- operation
UPDATE repair_tickets
SET status = 'completed',
    fee = 1200.00,
    completed_date = '2026-12-11'
WHERE ticket_id = 11;

-- After
SELECT * FROM repair_tickets WHERE ticket_id = 11;

-- =========================================================
-- OPERATION 6: Receive stock from a supplier
-- =========================================================
-- Before
SELECT * FROM branch_stock WHERE branch_id = 2 AND product_id = 28;

-- operation
UPDATE branch_stock
SET quantity = quantity + 10
WHERE branch_id = 2 AND product_id = 28;

-- After
SELECT * FROM branch_stock WHERE branch_id = 2 AND product_id = 28;

-- =========================================================
-- OPERATION 7: Order that fails midway (not enough stock) -> undoes itself
-- add_order_item checks stock inside a transaction and rolls back on any problem
-- =========================================================
-- Before
SELECT quantity AS stock_b1_p2 FROM branch_stock WHERE branch_id = 1 AND product_id = 2;

-- Operation
INSERT INTO orders (customer_id, cashier_id, branch_id, status)
VALUES (2, 6, 1, 'pending');
SET @new_order = LAST_INSERT_ID();

CALL add_order_item(@new_order, 2, 20);   -- branch 1 only has 8 -> rejected and rolled back

-- After: no item was added and the stock is unchanged
SELECT COUNT(*) AS items_in_new_order FROM order_items WHERE order_id = @new_order;
SELECT quantity AS stock_b1_p2 FROM branch_stock WHERE branch_id = 1 AND product_id = 2;

-- =========================================================
-- OPERATION 8: Order where only part of the work is undone (SAVEPOINT)
-- Item A is available, item B is not -> keep A, undo only B
-- =========================================================
-- Before
SELECT product_id, quantity FROM branch_stock WHERE branch_id = 3 AND product_id IN (4, 25);

-- Operation
START TRANSACTION;

INSERT INTO orders (customer_id, cashier_id, branch_id, status)
VALUES (3, 10, 3, 'pending');
SET @o = LAST_INSERT_ID();

-- item A: 1 x Reno 11
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES (@o, 4, 1, 13000.00);
UPDATE branch_stock SET quantity = quantity - 1 WHERE branch_id = 3 AND product_id = 4;

SAVEPOINT after_item_a;

-- item B: 3 x Smart TV 55 inch
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES (@o, 25, 3, 21000.00);

-- check item B against the stock of branch 3
SELECT quantity INTO @stock_b FROM branch_stock WHERE branch_id = 3 AND product_id = 25 FOR UPDATE;
SELECT @stock_b AS stock_of_item_b, 3 AS requested,
       IF(@stock_b < 3, 'NOT ENOUGH STOCK: undo item B only', 'OK') AS decision;

ROLLBACK TO SAVEPOINT after_item_a;   -- undoes item B only, item A stays

COMMIT;

-- After: item A (and its stock change) are kept, item B is gone
SELECT * FROM order_items WHERE order_id = @o;
SELECT product_id, quantity FROM branch_stock WHERE branch_id = 3 AND product_id IN (4, 25);

-- =========================================================
-- OPERATION 9: Update records based on the result of another query
-- Raise the price by 5% of every product that sold 6 or more units in paid orders
-- =========================================================
-- Before
SELECT product_id, name, price FROM products
WHERE product_id IN (SELECT oi.product_id
                     FROM order_items oi
                     JOIN orders o ON o.order_id = oi.order_id
                     WHERE o.status = 'paid'
                     GROUP BY oi.product_id
                     HAVING SUM(oi.quantity) >= 6);

-- Operation
UPDATE products
SET price = ROUND(price * 1.05, 2)
WHERE product_id IN (SELECT oi.product_id
                     FROM order_items oi
                     JOIN orders o ON o.order_id = oi.order_id
                     WHERE o.status = 'paid'
                     GROUP BY oi.product_id
                     HAVING SUM(oi.quantity) >= 6);

-- After
SELECT product_id, name, price FROM products WHERE product_id IN (13, 20, 23);

-- =========================================================
-- OPERATION 10: What happens to child rows on delete / update of a parent
-- Each demo runs inside a transaction and is rolled back, so the data stays intact
-- =========================================================
-- 10a) DELETE a parent whose children use CASCADE: deleting order 47 deletes its items
START TRANSACTION;
SELECT COUNT(*) AS items_before FROM order_items WHERE order_id = 47;
DELETE FROM orders WHERE order_id = 47;
SELECT COUNT(*) AS items_after FROM order_items WHERE order_id = 47;
ROLLBACK;

-- 10b) UPDATE a parent key with ON UPDATE CASCADE: renumbering branch 5 updates its employees
START TRANSACTION;
SELECT employee_id, branch_id FROM employees WHERE branch_id = 5;
UPDATE branches SET branch_id = 50 WHERE branch_id = 5;
SELECT employee_id, branch_id FROM employees WHERE branch_id = 50;
ROLLBACK;

-- 10c) DELETE a parent whose children use RESTRICT: order 1 has payments, so it is blocked
--      (expected error 1451)
DELETE FROM orders WHERE order_id = 1;
