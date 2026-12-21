USE electronicsDB;

-- =========================================================
-- Integrity test
-- =========================================================
-- test[1] -------------------------------------------------
-- Stock can never drop below zero. Trying to set quantity to -5
SELECT * FROM branch_stock WHERE branch_id = 1 AND product_id = 1;

UPDATE branch_stock
SET quantity = -5
WHERE branch_id = 1 AND product_id = 1;

-- test[2] -------------------------------------------------
-- Employee 6 cannot be set as their own manager.
SELECT employee_id, fname, lname, manager_id
FROM employees
WHERE employee_id = 6;

UPDATE employees
SET manager_id = 6
WHERE employee_id = 6;

-- test[3] -------------------------------------------------
-- A repair cannot be finished before the store even received it.
SELECT ticket_id, status, received_date, completed_date
FROM repair_tickets
WHERE ticket_id = 11;

UPDATE repair_tickets
SET status = 'completed', completed_date = '2026-10-01'
WHERE ticket_id = 11;

-- test[4] -------------------------------------------------
-- Two customers cannot share the same email address.
SELECT customer_id, fname, lname, email
FROM customers
WHERE email = 'ali.mansour@example.com';

INSERT INTO customers (fname, lname, email, join_date)
VALUES ('Test', 'User', 'ali.mansour@example.com', '2026-12-09');

-- test[5] -------------------------------------------------
-- Customer 1 already has a loyalty card. Giving them a second one
SELECT * FROM loyalty_cards WHERE customer_id = 1;

INSERT INTO loyalty_cards (customer_id, card_number, issue_date, points)
VALUES (1, 'LC-999999', '2026-12-09', 0);

-- test[6] -------------------------------------------------
-- Trying to add a product that does not exist (product_id = 999) to order 40.
SELECT * FROM order_items WHERE order_id = 40;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (40, 999, 1, 5000.00);

-- =========================================================
-- Procedures Testing
-- =========================================================
-- 1) place order: show stock before / after
SELECT * FROM branch_stock WHERE branch_id = 1;
CALL sp_place_order(1, 2, 1,  1, 2,  2, 1, @order_id);
SELECT @order_id;
SELECT * FROM orders WHERE order_id = @order_id;
SELECT * FROM order_items WHERE order_id = @order_id;
SELECT * FROM branch_stock WHERE branch_id = 1;

-- 1b) fails midway (2nd item has no stock) -> everything undone
CALL sp_place_order(2, 2, 1,  3, 1,  1, 99, @o);   -- ERROR
SELECT COUNT(*) FROM orders;                        -- unchanged
SELECT * FROM branch_stock WHERE branch_id = 1;     -- unchanged

-- 2) pay in two parts: pending, then paid + loyalty points
CALL sp_pay_order(@order_id, 1000, 'cash');
SELECT order_id, status FROM orders WHERE order_id = @order_id;
CALL sp_pay_order(@order_id, 1050, 'card');
SELECT order_id, status FROM orders WHERE order_id = @order_id;
SELECT customer_id, points FROM loyalty_cards;

-- 3) cancel: stock comes back
CALL sp_place_order(3, 2, 1,  3, 2, NULL, NULL, @o3);
SELECT * FROM branch_stock WHERE branch_id = 1;
CALL sp_cancel_order(@o3);
SELECT * FROM branch_stock WHERE branch_id = 1;

-- 4) repair ticket (in warranty -> fee 0)
CALL sp_open_repair_ticket(1, 1, 3, 'screen cracked');

-- 5) transfer stock, then a failing transfer (rolled back)
CALL sp_transfer_stock(1, 2, 2, 4);
CALL sp_transfer_stock(1, 2, 2, 500); -- ERROR
SELECT * FROM branch_stock ORDER BY branch_id, product_id;

-- 6) partial rollback: 2nd product (id 999) doesn't exist, 1st stays
CALL sp_restock_branch(1, 3, 10, 999, 5);
SELECT * FROM branch_stock ORDER BY branch_id, product_id;

-- 7) update based on another query
SELECT product_id, price FROM products;
CALL sp_raise_prices_bestsellers(1, 10);
SELECT product_id, price FROM products;
