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
