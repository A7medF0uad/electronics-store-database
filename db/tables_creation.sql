DROP DATABASE IF EXISTS electronicsDB;
-- =========================================================
-- Data Base Build
-- =========================================================
CREATE DATABASE electronicsDB;
USE electronicsDB;

-- =========================================================
-- Tables Creation
-- =========================================================
CREATE TABLE branches(
    branch_id INT PRIMARY KEY AUTO_INCREMENT,

    name VARCHAR(30) UNIQUE, 
    city VARCHAR(30) NOT NULL,
    phone VARCHAR(20) null
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE employees(
    employee_id INT PRIMARY KEY AUTO_INCREMENT,
    manager_id INT,
    branch_id INT,

    fname VARCHAR (20) NOT NULL, 
    lname VARCHAR (20) NOT NULL, 
    role ENUM('cashier', 'technician', 'manager') NOT NULL, 
    salary DECIMAL(10,2) NOT NULL CHECK (salary > 0),
    hire_date DATE NOT NULL DEFAULT(CURRENT_DATE()),
    email VARCHAR(50) UNIQUE NOT NULL,

    CONSTRAINT FK__manager_id
    FOREIGN KEY (manager_id) REFERENCES employees(employee_id)
    ON DELETE SET NULL ON UPDATE CASCADE,

    CONSTRAINT FK_branch_id
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE customers(
    customer_id INT PRIMARY KEY AUTO_INCREMENT,

    fname VARCHAR (20) NOT NULL, 
    lname VARCHAR (20) NOT NULL, 
    email VARCHAR(50) NOT NULL	UNIQUE,
    phone	VARCHAR(20) NULL,
    join_date	DATE NOT NULL
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE loyalty_cards(
    card_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id	INT NOT NULL UNIQUE,

    card_number	VARCHAR(30) NOT NULL UNIQUE,
    issue_date DATE NOT NULL,
    points INT NOT NULL DEFAULT 0 CHECK (points >= 0),

    CONSTRAINT FK_customer_id
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE categories(
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE products(
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    category_id	INT NOT NULL,

    name VARCHAR(30) NOT NULL,
    brand VARCHAR(30) NOT NULL,
    price INT NOT NULL CHECK (price > 0),
    warranty_months INT NOT NULL DEFAULT 3 CHECK (warranty_months BETWEEN 0 AND 12),

    CONSTRAINT FK_category_id
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE suppliers(
    supplier_id INT PRIMARY KEY AUTO_INCREMENT,
    
    name VARCHAR(30) NOT NULL UNIQUE,
    phone VARCHAR(20) NULL,
    email VARCHAR(30) NULL UNIQUE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE product_suppliers(
    product_id INT NOT NULL,
    supplier_id INT NOT NULL,

    supply_price DECIMAL(10,2) NOT NULL CHECK (supply_price > 0),

    CONSTRAINT FK_product_id
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
    
    CONSTRAINT FK_supplier_id
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE branch_stock(
    branch_id INT NOT NULL,
    product_id INT NOT NULL,

    quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),

    CONSTRAINT FK_branch_id
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
    ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT FK_product_id
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE orders(
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    cashier_id INT NOT NULL,
    branch_id INT NOT NULL,

    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status ENUM('pending', 'paid', 'cancelled') NOT NULL DEFAULT 'pending',

    CONSTRAINT FK_customer_id
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT FK_cashier_id
    FOREIGN KEY (cashier_id) REFERENCES employees(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT FK_branch_id
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE order_items(
    order_id INT NOT NULL,
    product_id INT NOT NULL,

    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),

    CONSTRAINT FK_order_id
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT FK_product_id
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE payments(
    payment_id INT PRIMARY key AUTO_INCREMENT,
    order_id INT NOT NULL,

    amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    method ENUM('cash', 'card', 'bank_transfer') NOT NULL,
    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT FK_order_id
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE repair_tickets(
    ticket_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    product_id INT NOT NULL,
    technician_id INT NOT NULL,

    issue_description VARCHAR(150) NOT NULL,
    status ENUM('open', 'in_progress', 'completed', 'cancelled') NOT NULL DEFAULT 'open',
    fee	DECIMAL(10,2) NULL CHECK (fee IS NULL OR fee >= 0),
    received_date DATE NOT NULL DEFAULT (CURRENT_DATE()),
    completed_date	DATE NULL CHECK (completed_date IS NULL OR completed_date >= received_date),

    CONSTRAINT FK_customer_id
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT FK_product_id
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT FK_technician_id
    FOREIGN KEY (technician_id) REFERENCES employees(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- =========================================================
-- Triggers for electronicsDB
-- =========================================================
USE electronicsDB;
DELIMITER //

-- ===================== EMPLOYEES =====================
CREATE TRIGGER trg_employees_bi
BEFORE INSERT ON employees FOR EACH ROW
BEGIN
    IF NEW.hire_date > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'hire_date cannot be in the future';
    END IF;
    IF NEW.manager_id IS NOT NULL
       AND (SELECT role FROM employees WHERE employee_id = NEW.manager_id) <> 'manager' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'manager_id must reference an employee with role manager';
    END IF;
END //

CREATE TRIGGER trg_employees_bu
BEFORE UPDATE ON employees FOR EACH ROW
BEGIN
    DECLARE cur INT;
    DECLARE depth INT DEFAULT 0;

    IF NEW.manager_id IS NOT NULL THEN
        IF (SELECT role FROM employees WHERE employee_id = NEW.manager_id) <> 'manager' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'manager_id must reference an employee with role manager';
        END IF;

        SET cur = NEW.manager_id;
        WHILE cur IS NOT NULL AND depth < 50 DO
            IF cur = NEW.employee_id THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'an employee cannot be their own manager (directly or through a cycle)';
            END IF;
            SET cur = (SELECT manager_id FROM employees WHERE employee_id = cur);
            SET depth = depth + 1;
        END WHILE;
    END IF;

    IF OLD.role = 'manager' AND NEW.role <> 'manager'
       AND EXISTS (SELECT 1 FROM employees WHERE manager_id = OLD.employee_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'cannot change the role of a manager who still has subordinates';
    END IF;
END //

-- ================= CUSTOMERS / LOYALTY CARDS =================
CREATE TRIGGER trg_customers_bi
BEFORE INSERT ON customers FOR EACH ROW
BEGIN
    IF NEW.join_date > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'join_date cannot be in the future';
    END IF;
END //

CREATE TRIGGER trg_loyalty_cards_bi
BEFORE INSERT ON loyalty_cards FOR EACH ROW
BEGIN
    IF NEW.issue_date < (SELECT join_date FROM customers WHERE customer_id = NEW.customer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'loyalty card cannot be issued before the customer joined';
    END IF;
END //

-- ================= PRODUCTS / SUPPLIERS =================
CREATE TRIGGER trg_product_suppliers_bi
BEFORE INSERT ON product_suppliers FOR EACH ROW
BEGIN
    IF NEW.supply_price >= (SELECT price FROM products WHERE product_id = NEW.product_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'supply_price must be lower than the product selling price';
    END IF;
END //

CREATE TRIGGER trg_product_suppliers_bu
BEFORE UPDATE ON product_suppliers FOR EACH ROW
BEGIN
    IF NEW.supply_price >= (SELECT price FROM products WHERE product_id = NEW.product_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'supply_price must be lower than the product selling price';
    END IF;
END //

CREATE TRIGGER trg_products_bu
BEFORE UPDATE ON products FOR EACH ROW
BEGIN
    IF NEW.price <> OLD.price
       AND NEW.price <= COALESCE((SELECT MAX(supply_price) FROM product_suppliers WHERE product_id = NEW.product_id), 0) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'price cannot be lowered to or below a supplier price';
    END IF;
END //

-- ===================== ORDERS =====================
CREATE TRIGGER trg_orders_bi
BEFORE INSERT ON orders FOR EACH ROW
BEGIN
    IF (SELECT role FROM employees WHERE employee_id = NEW.cashier_id) <> 'cashier' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'cashier_id must reference an employee with role cashier';
    END IF;
    IF NOT ((SELECT branch_id FROM employees WHERE employee_id = NEW.cashier_id) <=> NEW.branch_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'the cashier does not work in the order branch';
    END IF;
    IF NEW.status <> 'pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'a new order must start as pending';
    END IF;
END //

CREATE TRIGGER trg_orders_bu
BEFORE UPDATE ON orders FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_paid  DECIMAL(12,2);

    IF OLD.status = 'cancelled' AND NEW.status <> 'cancelled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'a cancelled order cannot be changed';
    END IF;
    IF OLD.status = 'paid' AND NEW.status = 'pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'a paid order cannot go back to pending';
    END IF;
    IF NEW.customer_id <> OLD.customer_id OR NEW.branch_id <> OLD.branch_id OR NEW.cashier_id <> OLD.cashier_id THEN
        IF EXISTS (SELECT 1 FROM order_items WHERE order_id = OLD.order_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'customer, branch and cashier cannot change once the order has items';
        END IF;
    END IF;

    IF NEW.status = 'paid' AND OLD.status <> 'paid' THEN
        SET v_total = (SELECT COALESCE(SUM(quantity * unit_price), 0) FROM order_items WHERE order_id = OLD.order_id);
        SET v_paid  = (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE order_id = OLD.order_id);
        IF v_total = 0 OR v_paid < v_total THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'order cannot be paid: payments do not cover the order total';
        END IF;
    END IF;
END //

-- loyalty points (1 point per 100 currency units) + stock restore on cancel
CREATE TRIGGER trg_orders_au
AFTER UPDATE ON orders FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);
    SET v_total = (SELECT COALESCE(SUM(quantity * unit_price), 0) FROM order_items WHERE order_id = NEW.order_id);

    IF OLD.status <> 'paid' AND NEW.status = 'paid' THEN
        UPDATE loyalty_cards SET points = points + FLOOR(v_total / 100)
        WHERE customer_id = NEW.customer_id;
    END IF;

    IF OLD.status <> 'cancelled' AND NEW.status = 'cancelled' THEN
        UPDATE branch_stock b
        JOIN order_items i ON i.product_id = b.product_id
        SET b.quantity = b.quantity + i.quantity
        WHERE i.order_id = NEW.order_id AND b.branch_id = NEW.branch_id;

        IF OLD.status = 'paid' THEN
            UPDATE loyalty_cards SET points = GREATEST(points - FLOOR(v_total / 100), 0)
            WHERE customer_id = NEW.customer_id;
        END IF;
    END IF;
END //

-- ===================== ORDER ITEMS =====================
CREATE TRIGGER trg_order_items_bi
BEFORE INSERT ON order_items FOR EACH ROW
BEGIN
    DECLARE v_status ENUM('pending','paid','cancelled');
    DECLARE v_branch INT;
    DECLARE v_stock  INT;

    SET v_status = (SELECT status    FROM orders WHERE order_id = NEW.order_id);
    SET v_branch = (SELECT branch_id FROM orders WHERE order_id = NEW.order_id);

    IF v_status <> 'pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'items can only be added to a pending order';
    END IF;

    SET v_stock = (SELECT quantity FROM branch_stock WHERE branch_id = v_branch AND product_id = NEW.product_id);
    IF v_stock IS NULL OR v_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'insufficient stock in this branch for the requested quantity';
    END IF;
END //

CREATE TRIGGER trg_order_items_ai
AFTER INSERT ON order_items FOR EACH ROW
BEGIN
    UPDATE branch_stock
    SET quantity = quantity - NEW.quantity
    WHERE product_id = NEW.product_id
      AND branch_id = (SELECT branch_id FROM orders WHERE order_id = NEW.order_id);
END //

CREATE TRIGGER trg_order_items_bu
BEFORE UPDATE ON order_items FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'order items cannot be updated: delete the item and insert it again';
END //

CREATE TRIGGER trg_order_items_bd
BEFORE DELETE ON order_items FOR EACH ROW
BEGIN
    IF (SELECT status FROM orders WHERE order_id = OLD.order_id) <> 'pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'items can only be removed from a pending order';
    END IF;
END //

CREATE TRIGGER trg_order_items_ad
AFTER DELETE ON order_items FOR EACH ROW
BEGIN
    UPDATE branch_stock
    SET quantity = quantity + OLD.quantity
    WHERE product_id = OLD.product_id
      AND branch_id = (SELECT branch_id FROM orders WHERE order_id = OLD.order_id);
END //

-- ===================== PAYMENTS =====================
CREATE TRIGGER trg_payments_bi
BEFORE INSERT ON payments FOR EACH ROW
BEGIN
    DECLARE v_status ENUM('pending','paid','cancelled');
    DECLARE v_total  DECIMAL(12,2);
    DECLARE v_paid   DECIMAL(12,2);

    SET v_status = (SELECT status FROM orders WHERE order_id = NEW.order_id);
    SET v_total  = (SELECT COALESCE(SUM(quantity * unit_price), 0) FROM order_items WHERE order_id = NEW.order_id);
    SET v_paid   = (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE order_id = NEW.order_id);

    IF v_status = 'cancelled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'cannot pay a cancelled order';
    END IF;
    IF v_total = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'cannot pay an order that has no items';
    END IF;
    IF v_paid + NEW.amount > v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'payment exceeds the remaining balance of the order';
    END IF;
END //

CREATE TRIGGER trg_payments_ai
AFTER INSERT ON payments FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_paid  DECIMAL(12,2);

    SET v_total = (SELECT COALESCE(SUM(quantity * unit_price), 0) FROM order_items WHERE order_id = NEW.order_id);
    SET v_paid  = (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE order_id = NEW.order_id);

    IF v_paid >= v_total THEN
        UPDATE orders SET status = 'paid' WHERE order_id = NEW.order_id AND status = 'pending';
    END IF;
END //

CREATE TRIGGER trg_payments_bu
BEFORE UPDATE ON payments FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'payments cannot be modified';
END //

CREATE TRIGGER trg_payments_bd
BEFORE DELETE ON payments FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'payments cannot be deleted';
END //

-- ===================== REPAIR TICKETS =====================
CREATE TRIGGER trg_repair_tickets_bi
BEFORE INSERT ON repair_tickets FOR EACH ROW
BEGIN
    IF (SELECT role FROM employees WHERE employee_id = NEW.technician_id) <> 'technician' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'technician_id must reference an employee with role technician';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM orders o
        JOIN order_items i ON i.order_id = o.order_id
        JOIN products p    ON p.product_id = i.product_id
        WHERE o.customer_id = NEW.customer_id
          AND i.product_id  = NEW.product_id
          AND o.status = 'paid'
          AND DATE_ADD(DATE(o.order_date), INTERVAL p.warranty_months MONTH) >= COALESCE(NEW.received_date, CURRENT_DATE())
    ) THEN
        SET NEW.fee = 0;
    END IF;
END //

CREATE TRIGGER trg_repair_tickets_bu
BEFORE UPDATE ON repair_tickets FOR EACH ROW
BEGIN
    IF NEW.technician_id <> OLD.technician_id
       AND (SELECT role FROM employees WHERE employee_id = NEW.technician_id) <> 'technician' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'technician_id must reference an employee with role technician';
    END IF;

    IF OLD.status IN ('completed', 'cancelled') AND NEW.status <> OLD.status THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'a completed or cancelled ticket cannot be reopened';
    END IF;

    IF NEW.status = 'completed' THEN
        IF NEW.fee IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'set the fee before completing the ticket';
        END IF;
        IF NEW.completed_date IS NULL THEN
            SET NEW.completed_date = CURRENT_DATE();
        END IF;
    ELSEIF NEW.completed_date IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'completed_date is only allowed on completed tickets';
    END IF;
END //

DELIMITER ;

USE electronicsDB;
DELIMITER //

-- =========================================================
-- Procedures for electronicsDB
-- =========================================================

-- 1) Place an order (all-or-nothing: no stock -> everything is rolled back)
CREATE PROCEDURE sp_place_order(
    IN  p_customer INT, IN p_cashier INT, IN p_branch INT,
    IN  p_prod1 INT, IN p_qty1 INT,
    IN  p_prod2 INT, IN p_qty2 INT,          -- p_prod2 may be NULL
    OUT p_order_id INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_order_id = NULL;
        RESIGNAL;
    END;

    START TRANSACTION;
    INSERT INTO orders(customer_id, cashier_id, branch_id) VALUES (p_customer, p_cashier, p_branch);
    SET p_order_id = LAST_INSERT_ID();

    INSERT INTO order_items(order_id, product_id, quantity, unit_price)
    SELECT p_order_id, product_id, p_qty1, price FROM products WHERE product_id = p_prod1;

    IF p_prod2 IS NOT NULL THEN
        INSERT INTO order_items(order_id, product_id, quantity, unit_price)
        SELECT p_order_id, product_id, p_qty2, price FROM products WHERE product_id = p_prod2;
    END IF;
    COMMIT;   -- triggers already deducted the stock
END //

-- 2) Pay an order (trigger flips the order to 'paid' and adds loyalty points when fully paid)
CREATE PROCEDURE sp_pay_order(IN p_order INT, IN p_amount DECIMAL(10,2), IN p_method VARCHAR(20))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    INSERT INTO payments(order_id, amount, method) VALUES (p_order, p_amount, p_method);
    COMMIT;
END //

-- 3) Cancel an order (trigger restores stock and reverses points)
CREATE PROCEDURE sp_cancel_order(IN p_order INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM orders WHERE order_id = p_order) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'order not found';
    END IF;
    UPDATE orders SET status = 'cancelled' WHERE order_id = p_order;
    COMMIT;
END //

-- 4) Open a repair ticket (trigger makes it free when the warranty is valid)
CREATE PROCEDURE sp_open_repair_ticket(
    IN p_customer INT, IN p_product INT, IN p_technician INT, IN p_issue VARCHAR(150))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    INSERT INTO repair_tickets(customer_id, product_id, technician_id, issue_description)
    VALUES (p_customer, p_product, p_technician, p_issue);
    COMMIT;
    SELECT * FROM repair_tickets WHERE ticket_id = LAST_INSERT_ID();
END //

-- 5) Transfer stock between branches (not enough stock -> full rollback)
CREATE PROCEDURE sp_transfer_stock(IN p_from INT, IN p_to INT, IN p_product INT, IN p_qty INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    UPDATE branch_stock SET quantity = quantity - p_qty
    WHERE branch_id = p_from AND product_id = p_product;          -- CHECK (quantity >= 0) fails if short
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'source branch does not stock this product';
    END IF;
    INSERT INTO branch_stock(branch_id, product_id, quantity) VALUES (p_to, p_product, p_qty)
    ON DUPLICATE KEY UPDATE quantity = quantity + p_qty;
    COMMIT;
END //

-- 6) Restock a branch with two products: if the 2nd fails, ONLY the 2nd is undone (SAVEPOINT)
CREATE PROCEDURE sp_restock_branch(
    IN p_branch INT, IN p_prod1 INT, IN p_qty1 INT, IN p_prod2 INT, IN p_qty2 INT)
BEGIN
    DECLARE v_failed TINYINT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_failed = 1;

    START TRANSACTION;
    INSERT INTO branch_stock(branch_id, product_id, quantity) VALUES (p_branch, p_prod1, p_qty1)
    ON DUPLICATE KEY UPDATE quantity = quantity + p_qty1;
    IF v_failed = 1 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'first product failed: nothing was restocked';
    END IF;

    SAVEPOINT second_item;
    INSERT INTO branch_stock(branch_id, product_id, quantity) VALUES (p_branch, p_prod2, p_qty2)
    ON DUPLICATE KEY UPDATE quantity = quantity + p_qty2;
    IF v_failed = 1 THEN
        ROLLBACK TO SAVEPOINT second_item;
        SELECT 'second product failed and was undone; first product kept' AS result;
    ELSE
        SELECT 'both products restocked' AS result;
    END IF;
    COMMIT;
END //

-- 7) Update rows based on another query: raise the price of best sellers
CREATE PROCEDURE sp_raise_prices_bestsellers(IN p_min_units INT, IN p_percent DECIMAL(5,2))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    UPDATE products
    SET price = ROUND(price * (1 + p_percent / 100))
    WHERE product_id IN (
        SELECT oi.product_id
        FROM order_items oi
        JOIN orders o ON o.order_id = oi.order_id
        WHERE o.status = 'paid'
        GROUP BY oi.product_id
        HAVING SUM(oi.quantity) > p_min_units
    );
    SELECT ROW_COUNT() AS products_updated;
    COMMIT;
END //

DELIMITER ;