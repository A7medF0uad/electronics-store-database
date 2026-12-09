DROP DATABASE IF EXISTS electronicsDB;
-- =========================================================
-- Data Base Build (fixed version)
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
    phone VARCHAR(20) NULL
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE employees(
    employee_id INT PRIMARY KEY AUTO_INCREMENT,
    manager_id INT,
    branch_id INT,

    fname VARCHAR(20) NOT NULL,
    lname VARCHAR(20) NOT NULL,
    role ENUM('cashier', 'technician', 'manager') NOT NULL,
    salary DECIMAL(10,2) NOT NULL CHECK (salary > 0),
    hire_date DATE NOT NULL DEFAULT (CURRENT_DATE()),
    email VARCHAR(50) UNIQUE NOT NULL,

    CONSTRAINT fk_employees_manager
    FOREIGN KEY (manager_id) REFERENCES employees(employee_id)
    ON DELETE SET NULL ON UPDATE CASCADE,

    CONSTRAINT fk_employees_branch
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE customers(
    customer_id INT PRIMARY KEY AUTO_INCREMENT,

    fname VARCHAR(20) NOT NULL,
    lname VARCHAR(20) NOT NULL,
    email VARCHAR(50) NOT NULL UNIQUE,
    phone VARCHAR(20) NULL,
    join_date DATE NOT NULL
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE loyalty_cards(
    card_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL UNIQUE,

    card_number VARCHAR(30) NOT NULL UNIQUE,
    issue_date DATE NOT NULL,
    points INT NOT NULL DEFAULT 0 CHECK (points >= 0),

    CONSTRAINT fk_loyalty_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE categories(
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE products(
    product_id INT PRIMARY KEY AUTO_INCREMENT,

    name VARCHAR(30) NOT NULL,
    brand VARCHAR(30) NOT NULL,
    price DECIMAL(10,2) NOT NULL CHECK (price > 0),
    warranty_months INT NOT NULL DEFAULT 3 CHECK (warranty_months BETWEEN 0 AND 12),
    category_id INT NOT NULL,

    CONSTRAINT fk_products_category
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE suppliers(
    supplier_id INT PRIMARY KEY AUTO_INCREMENT,

    name VARCHAR(30) NOT NULL UNIQUE,
    phone VARCHAR(20) NULL,
    email VARCHAR(50) NULL UNIQUE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE product_suppliers(
    product_id INT NOT NULL,
    supplier_id INT NOT NULL,

    supply_price DECIMAL(10,2) NOT NULL CHECK (supply_price > 0),

    PRIMARY KEY (product_id, supplier_id),

    CONSTRAINT fk_ps_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_ps_supplier
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE branch_stock(
    branch_id INT NOT NULL,
    product_id INT NOT NULL,

    quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),

    PRIMARY KEY (branch_id, product_id),

    CONSTRAINT fk_stock_branch
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
    ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_stock_product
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

    CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_orders_cashier
    FOREIGN KEY (cashier_id) REFERENCES employees(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_orders_branch
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE order_items(
    order_id INT NOT NULL,
    product_id INT NOT NULL,

    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),

    PRIMARY KEY (order_id, product_id),

    CONSTRAINT fk_items_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_items_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE payments(
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,

    amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    method ENUM('cash', 'card', 'bank_transfer') NOT NULL,
    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_payments_order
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
    fee DECIMAL(10,2) NULL CHECK (fee IS NULL OR fee >= 0),
    received_date DATE NOT NULL DEFAULT (CURRENT_DATE()),
    completed_date DATE NULL,

    -- table-level CHECK: it compares two columns, which MySQL only allows here
    CONSTRAINT chk_repairs_dates
    CHECK (completed_date IS NULL OR completed_date >= received_date),

    CONSTRAINT fk_repairs_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_repairs_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_repairs_technician
    FOREIGN KEY (technician_id) REFERENCES employees(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- =========================================================
-- Business rules that column constraints cannot enforce
-- =========================================================
DELIMITER //

-- Rule: an employee cannot be their own manager
CREATE TRIGGER ch_employees_manager_id
BEFORE INSERT ON employees
FOR EACH ROW
BEGIN
    IF NEW.manager_id = NEW.employee_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'an employee cannot be their own manager';
    END IF;
END //

CREATE TRIGGER up_employees_manager_id
BEFORE UPDATE ON employees
FOR EACH ROW
BEGIN
    IF NEW.manager_id = NEW.employee_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'an employee cannot be their own manager';
    END IF;
END //

-- Rule: an order must be handled by a cashier who works at the order's branch
CREATE TRIGGER ch_orders_cashier
BEFORE INSERT ON orders
FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(20);
    DECLARE v_branch INT;
    SELECT role, branch_id INTO v_role, v_branch
    FROM employees WHERE employee_id = NEW.cashier_id;
    IF v_role IS NOT NULL AND v_role <> 'cashier' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'orders can only be handled by an employee with role cashier';
    END IF;
    IF v_branch <> NEW.branch_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'the cashier must work at the branch of the order';
    END IF;
END //

CREATE TRIGGER up_orders_cashier
BEFORE UPDATE ON orders
FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(20);
    DECLARE v_branch INT;
    SELECT role, branch_id INTO v_role, v_branch
    FROM employees WHERE employee_id = NEW.cashier_id;
    IF v_role IS NOT NULL AND v_role <> 'cashier' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'orders can only be handled by an employee with role cashier';
    END IF;
    IF v_branch <> NEW.branch_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'the cashier must work at the branch of the order';
    END IF;
END //

-- Rule: repair tickets can only be assigned to a technician
CREATE TRIGGER ch_repairs_technician
BEFORE INSERT ON repair_tickets
FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(20);
    SELECT role INTO v_role FROM employees WHERE employee_id = NEW.technician_id;
    IF v_role IS NOT NULL AND v_role <> 'technician' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'repair tickets can only be assigned to a technician';
    END IF;
END //

CREATE TRIGGER up_repairs_technician
BEFORE UPDATE ON repair_tickets
FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(20);
    SELECT role INTO v_role FROM employees WHERE employee_id = NEW.technician_id;
    IF v_role IS NOT NULL AND v_role <> 'technician' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'repair tickets can only be assigned to a technician';
    END IF;
END //

-- Rule: no payment on a cancelled order, and payments can never exceed the order total
CREATE TRIGGER ch_payments_total
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_paid DECIMAL(12,2);
    SELECT status INTO v_status FROM orders WHERE order_id = NEW.order_id;
    IF v_status = 'cancelled' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'a cancelled order cannot be paid';
    END IF;
    SELECT COALESCE(SUM(quantity * unit_price), 0) INTO v_total
    FROM order_items WHERE order_id = NEW.order_id;
    SELECT COALESCE(SUM(amount), 0) INTO v_paid
    FROM payments WHERE order_id = NEW.order_id;
    IF v_paid + NEW.amount > v_total THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'total payments cannot exceed the order total';
    END IF;
END //

-- Rule: an item can only be sold if the branch has enough stock.
-- Checked inside a transaction; on any problem everything is rolled back.
CREATE PROCEDURE add_order_item(IN p_order_id INT, IN p_product_id INT, IN p_qty INT)
BEGIN
    DECLARE v_branch INT;
    DECLARE v_status VARCHAR(20);
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT branch_id, status INTO v_branch, v_status
    FROM orders WHERE order_id = p_order_id FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'order not found';
    END IF;
    IF v_status <> 'pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'items can only be added to a pending order';
    END IF;

    SELECT quantity INTO v_stock
    FROM branch_stock
    WHERE branch_id = v_branch AND product_id = p_product_id FOR UPDATE;

    IF v_stock IS NULL OR v_stock < p_qty THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'not enough stock in this branch';
    END IF;

    SELECT price INTO v_price FROM products WHERE product_id = p_product_id;

    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    VALUES (p_order_id, p_product_id, p_qty, v_price)
    ON DUPLICATE KEY UPDATE quantity = quantity + p_qty;

    UPDATE branch_stock
    SET quantity = quantity - p_qty
    WHERE branch_id = v_branch AND product_id = p_product_id;

    COMMIT;
END //
DELIMITER ;

-- =========================================================
-- 1) BRANCHES (5) - branch 5 is new: no stock, no orders; phone NULL for 4 and 5
-- =========================================================
INSERT INTO branches (branch_id, name, city, phone) VALUES
(1, 'Alex Smouha',      'Alexandria', '03-5551001'),
(2, 'Cairo Nasr City',  'Cairo',      '02-2551002'),
(3, 'Giza Mohandessin', 'Giza',       '02-3551003'),
(4, 'Mansoura Branch',  'Mansoura',   NULL),
(5, 'Tanta Branch',     'Tanta',      NULL);

-- =========================================================
-- 2) CATEGORIES (10) - 'Cameras' has no products
-- =========================================================
INSERT INTO categories (category_id, name) VALUES
(1,  'Smartphones'),
(2,  'Laptops'),
(3,  'Tablets'),
(4,  'Headphones'),
(5,  'Smart Watches'),
(6,  'Accessories'),
(7,  'TVs'),
(8,  'Gaming'),
(9,  'Cameras'),
(10, 'Speakers');

-- =========================================================
-- 3) SUPPLIERS (10) - supplier 10 supplies nothing; some phone/email NULL
-- =========================================================
INSERT INTO suppliers (supplier_id, name, phone, email) VALUES
(1,  'Egypt Tech Distribution', '02-2700001',  'sales@egtech.eg'),
(2,  'Nile Mobile Supplies',    '02-2700002',  'info@nilemobile.eg'),
(3,  'Delta Electronics',       '040-3300003', 'orders@deltael.eg'),
(4,  'Cairo Computers Co',      '02-2700004',  'sales@cairocomp.eg'),
(5,  'Alex Gadgets Trading',    '03-4800005',  'hello@alexgadgets.eg'),
(6,  'Pyramids Audio',          '02-2700006',  'audio@pyramids.eg'),
(7,  'Orient Digital',          '02-2700007',  'support@orientdig.eg'),
(8,  'Sinai Imports',           '02-2700008',  NULL),
(9,  'Delta Gaming Hub',        NULL,          'games@deltagaming.eg'),
(10, 'Future Parts Co',         NULL,          NULL);

-- =========================================================
-- 4) EMPLOYEES (16) - managers first (self-reference), then staff
-- =========================================================
INSERT INTO employees (employee_id, manager_id, branch_id, fname, lname, role, salary, hire_date, email) VALUES
-- General manager (no manager) + branch managers
(1,  NULL, 1, 'Ahmed',   'Hassan',   'manager',    25000.00, '2022-01-10', 'ahmed.hassan@store.eg'),
(2,  1,    2, 'Mona',    'Fathy',    'manager',    18000.00, '2022-03-01', 'mona.fathy@store.eg'),
(3,  1,    3, 'Khaled',  'Ibrahim',  'manager',    17500.00, '2022-06-15', 'khaled.ibrahim@store.eg'),
(4,  1,    4, 'Sara',    'Mahmoud',  'manager',    16500.00, '2023-02-01', 'sara.mahmoud@store.eg'),
(5,  1,    5, 'Omar',    'Tarek',    'manager',    16000.00, '2026-05-20', 'omar.tarek@store.eg'),
-- Cashiers
(6,  1,    1, 'Youssef', 'Adel',     'cashier',     8000.00, '2023-04-01', 'youssef.adel@store.eg'),
(7,  1,    1, 'Nour',    'Hany',     'cashier',     7800.00, '2023-09-10', 'nour.hany@store.eg'),
(8,  2,    2, 'Hana',    'Samir',    'cashier',     8200.00, '2023-05-05', 'hana.samir@store.eg'),
(9,  2,    2, 'Mostafa', 'Ali',      'cashier',     7600.00, '2024-01-20', 'mostafa.ali@store.eg'),
(10, 3,    3, 'Rania',   'Mostafa',  'cashier',     7900.00, '2023-11-12', 'rania.mostafa@store.eg'),
(11, 4,    4, 'Karim',   'Nabil',    'cashier',     7500.00, '2024-03-03', 'karim.nabil@store.eg'),
(12, 5,    5, 'Dina',    'Wael',     'cashier',     7200.00, '2026-06-01', 'dina.wael@store.eg'),
-- Technicians
(13, 1,    1, 'Hossam',  'Reda',     'technician', 10500.00, '2022-08-01', 'hossam.reda@store.eg'),
(14, 2,    2, 'Amr',     'Saeed',    'technician', 10000.00, '2023-01-15', 'amr.saeed@store.eg'),
(15, 3,    3, 'Mahmoud', 'Fouad',    'technician',  9800.00, '2023-07-01', 'mahmoud.fouad@store.eg'),
(16, 4,    4, 'Ibrahim', 'Gamal',    'technician',  9500.00, '2024-05-10', 'ibrahim.gamal@store.eg');

-- =========================================================
-- 5) CUSTOMERS (15) - customers 13-15 never order; some phones NULL
-- =========================================================
INSERT INTO customers (customer_id, fname, lname, email, phone, join_date) VALUES
(1,  'Ali',    'Mansour', 'ali.mansour@example.com',   '01012345601', '2025-11-10'),
(2,  'Mariam', 'Khaled',  'mariam.khaled@example.com', '01112345602', '2025-12-03'),
(3,  'Yara',   'Fawzy',   'yara.fawzy@example.com',    NULL,          '2026-01-15'),
(4,  'Tamer',  'Ezzat',   'tamer.ezzat@example.com',   '01212345604', '2026-02-02'),
(5,  'Salma',  'Gaber',   'salma.gaber@example.com',   '01512345605', '2026-03-12'),
(6,  'Hady',   'Mounir',  'hady.mounir@example.com',   '01012345606', '2026-04-08'),
(7,  'Farah',  'Yehia',   'farah.yehia@example.com',   NULL,          '2026-04-20'),
(8,  'Adham',  'Sherif',  'adham.sherif@example.com',  '01112345608', '2026-05-05'),
(9,  'Laila',  'Hosny',   'laila.hosny@example.com',   '01212345609', '2026-05-18'),
(10, 'Bassem', 'Zaki',    'bassem.zaki@example.com',   '01512345610', '2026-05-27'),
(11, 'Nada',   'Osama',   'nada.osama@example.com',    NULL,          '2026-06-30'),
(12, 'Ziad',   'Lotfy',   'ziad.lotfy@example.com',    '01012345612', '2026-07-04'),
(13, 'Heba',   'Ragab',   'heba.ragab@example.com',    '01112345613', '2026-09-01'),
(14, 'Marwan', 'Essam',   'marwan.essam@example.com',  NULL,          '2026-10-15'),
(15, 'Jana',   'Kamel',   'jana.kamel@example.com',    '01212345615', '2026-11-20');

-- =========================================================
-- 6) LOYALTY CARDS (9) - 1:1 with customers; customers 10-15 have no card
-- =========================================================
INSERT INTO loyalty_cards (card_id, customer_id, card_number, issue_date, points) VALUES
(1, 1, 'LC-100001', '2025-11-10', 1850),
(2, 2, 'LC-100002', '2025-12-03',  920),
(3, 3, 'LC-100003', '2026-01-15',  640),
(4, 4, 'LC-100004', '2026-02-02',  210),
(5, 5, 'LC-100005', '2026-03-12',  730),
(6, 6, 'LC-100006', '2026-04-08',  380),
(7, 7, 'LC-100007', '2026-04-20',  150),
(8, 8, 'LC-100008', '2026-05-05',  410),
(9, 9, 'LC-100009', '2026-12-01',    0);

-- =========================================================
-- 7) PRODUCTS (31) - products 12, 22, 27, 29, 31 are never sold
-- =========================================================
INSERT INTO products (product_id, name, brand, price, warranty_months, category_id) VALUES
-- Smartphones
(1,  'Galaxy A55',            'Samsung',   14500, 12, 1),
(2,  'iPhone 15',             'Apple',     38000, 12, 1),
(3,  'Redmi Note 13',         'Xiaomi',     9500, 12, 1),
(4,  'Reno 11',               'Oppo',      13000, 12, 1),
(5,  'Moto G54',              'Motorola',   7500,  6, 1),
-- Laptops
(6,  'ThinkPad E14',          'Lenovo',    32000, 12, 2),
(7,  'Pavilion 15',           'HP',        27500, 12, 2),
(8,  'Vivobook 15',           'Asus',      24000, 12, 2),
(9,  'MacBook Air M2',        'Apple',     52000, 12, 2),
-- Tablets
(10, 'Galaxy Tab S9 FE',      'Samsung',   16500, 12, 3),
(11, 'iPad 10th Gen',         'Apple',     19500, 12, 3),
(12, 'Xiaomi Pad 6',          'Xiaomi',    12000,  6, 3),
-- Headphones
(13, 'AirPods Pro 2',         'Apple',      9800, 12, 4),
(14, 'WH-1000XM5',            'Sony',      14000, 12, 4),
(15, 'Galaxy Buds2 Pro',      'Samsung',    5200,  6, 4),
(16, 'Tune 510BT',            'JBL',        1400,  3, 4),
-- Smart watches
(17, 'Watch Series 9',        'Apple',     17500, 12, 5),
(18, 'Galaxy Watch 6',        'Samsung',    8800, 12, 5),
(19, 'Mi Band 8',             'Xiaomi',     1500,  6, 5),
-- Accessories
(20, '20W USB-C Charger',     'Anker',       450,  3, 6),
(21, 'Braided Cable 2m',      'Ugreen',      220,  0, 6),
(22, 'Laptop Sleeve 15 inch', 'Targus',      600,  0, 6),
(23, 'Wireless Mouse M185',   'Logitech',    450,  3, 6),
(24, 'Power Bank 20000mAh',   'Anker',      1250,  6, 6),
-- TVs
(25, 'Smart TV 55 inch 4K',   'Samsung',   21000, 12, 7),
(26, 'Smart TV 43 inch',      'LG',        13500, 12, 7),
(27, 'Bravia 50 inch',        'Sony',      24500, 12, 7),
-- Gaming
(28, 'PlayStation 5',         'Sony',      24000, 12, 8),
(29, 'Xbox Series S',         'Microsoft', 14500, 12, 8),
(30, 'DualSense Controller',  'Sony',       3000,  6, 8),
-- Speakers
(31, 'Flip 6',                'JBL',        4200,  6, 10);

-- =========================================================
-- 8) PRODUCT_SUPPLIERS (M:N) - product 31 has no supplier, supplier 10 has no product
-- =========================================================
INSERT INTO product_suppliers (product_id, supplier_id, supply_price) VALUES
(1, 2, 12800.00), (1, 1, 13100.00),
(2, 2, 34500.00),
(3, 2,  8200.00), (3, 7,  8400.00),
(4, 2, 11400.00),
(5, 7,  6400.00),
(6, 4, 28500.00), (6, 1, 29200.00),
(7, 4, 24200.00),
(8, 4, 21000.00), (8, 1, 21500.00),
(9, 1, 47500.00),
(10, 1, 14200.00),
(11, 1, 17400.00),
(12, 7, 10200.00),
(13, 6,  8500.00), (13, 1,  8700.00),
(14, 6, 12000.00),
(15, 6,  4300.00),
(16, 6,  1000.00),
(17, 1, 15800.00),
(18, 3,  7500.00),
(19, 5,  1100.00), (19, 7,  1150.00),
(20, 5,   300.00),
(21, 5,   120.00),
(22, 5,   380.00),
(23, 3,   330.00), (23, 5,   350.00),
(24, 5,   950.00),
(25, 3, 18000.00),
(26, 3, 11500.00), (26, 8, 11800.00),
(27, 3, 21800.00),
(28, 9, 21500.00),
(29, 9, 13000.00),
(30, 9,  2500.00), (30, 1,  2600.00);

-- =========================================================
-- 9) BRANCH_STOCK - branch 5 has no stock; some rows have quantity 0; product 31 not stocked
-- =========================================================
INSERT INTO branch_stock (branch_id, product_id, quantity) VALUES
-- Branch 1
(1, 1, 15), (1, 2, 8),  (1, 3, 25), (1, 6, 6),  (1, 9, 4),  (1, 13, 20), (1, 14, 7),
(1, 17, 5), (1, 20, 60), (1, 21, 100), (1, 24, 30), (1, 25, 5), (1, 28, 3), (1, 30, 12),
-- Branch 2
(2, 1, 20), (2, 2, 10), (2, 4, 12), (2, 5, 18), (2, 7, 9),  (2, 8, 11), (2, 10, 7),
(2, 11, 6), (2, 16, 40), (2, 19, 35), (2, 23, 50), (2, 26, 8), (2, 28, 0), (2, 29, 4),
-- Branch 3
(3, 3, 14), (3, 4, 9),  (3, 6, 5),  (3, 12, 3), (3, 15, 16), (3, 18, 8), (3, 22, 25),
(3, 24, 22), (3, 25, 0), (3, 27, 2), (3, 30, 9),
-- Branch 4
(4, 1, 10), (4, 3, 16), (4, 5, 9),  (4, 7, 4),  (4, 13, 12), (4, 16, 30), (4, 20, 45),
(4, 23, 28), (4, 26, 6);

-- =========================================================
-- 10) ORDERS (48) - Jun to Dec 2026: 38 paid, 5 pending, 5 cancelled
-- =========================================================
INSERT INTO orders (order_id, customer_id, cashier_id, branch_id, order_date, status) VALUES
(1,  1,  6,  1, '2026-06-03 11:20:00', 'paid'),
(2,  2,  8,  2, '2026-06-05 14:05:00', 'paid'),
(3,  3,  10, 3, '2026-06-09 16:40:00', 'paid'),
(4,  4,  11, 4, '2026-06-12 12:15:00', 'paid'),
(5,  5,  7,  1, '2026-06-18 13:30:00', 'paid'),
(6,  1,  6,  1, '2026-06-25 18:10:00', 'paid'),
(7,  6,  9,  2, '2026-06-28 10:45:00', 'cancelled'),
(8,  7,  10, 3, '2026-07-02 15:20:00', 'paid'),
(9,  8,  8,  2, '2026-07-06 17:00:00', 'paid'),
(10, 2,  9,  2, '2026-07-11 11:35:00', 'paid'),
(11, 9,  7,  1, '2026-07-15 19:25:00', 'paid'),
(12, 3,  10, 3, '2026-07-20 12:50:00', 'paid'),
(13, 10, 11, 4, '2026-07-23 13:10:00', 'paid'),
(14, 4,  11, 4, '2026-07-29 16:00:00', 'cancelled'),
(15, 5,  6,  1, '2026-08-01 10:30:00', 'paid'),
(16, 11, 8,  2, '2026-08-05 14:45:00', 'paid'),
(17, 6,  9,  2, '2026-08-09 18:20:00', 'paid'),
(18, 1,  7,  1, '2026-08-14 12:05:00', 'paid'),
(19, 12, 10, 3, '2026-08-19 15:55:00', 'paid'),
(20, 7,  10, 3, '2026-08-24 11:00:00', 'paid'),
(21, 8,  9,  2, '2026-08-28 17:30:00', 'paid'),
(22, 2,  8,  2, '2026-09-02 13:25:00', 'paid'),
(23, 9,  6,  1, '2026-09-06 16:15:00', 'paid'),
(24, 10, 11, 4, '2026-09-10 10:50:00', 'paid'),
(25, 3,  10, 3, '2026-09-14 14:20:00', 'cancelled'),
(26, 11, 9,  2, '2026-09-18 12:40:00', 'paid'),
(27, 5,  7,  1, '2026-09-23 18:35:00', 'paid'),
(28, 4,  11, 4, '2026-09-27 11:15:00', 'paid'),
(29, 1,  6,  1, '2026-10-02 15:05:00', 'paid'),
(30, 6,  8,  2, '2026-10-06 13:45:00', 'paid'),
(31, 12, 10, 3, '2026-10-10 17:10:00', 'paid'),
(32, 7,  10, 3, '2026-10-15 12:30:00', 'cancelled'),
(33, 8,  9,  2, '2026-10-19 16:25:00', 'paid'),
(34, 2,  8,  2, '2026-10-24 10:20:00', 'paid'),
(35, 9,  7,  1, '2026-10-29 19:00:00', 'paid'),
(36, 10, 11, 4, '2026-11-03 14:10:00', 'paid'),
(37, 3,  10, 3, '2026-11-07 11:50:00', 'paid'),
(38, 11, 9,  2, '2026-11-12 15:35:00', 'paid'),
(39, 1,  6,  1, '2026-11-16 12:25:00', 'paid'),
(40, 5,  7,  1, '2026-11-20 17:45:00', 'pending'),
(41, 4,  11, 4, '2026-11-24 13:00:00', 'pending'),
(42, 6,  8,  2, '2026-11-27 16:50:00', 'paid'),
(43, 12, 10, 3, '2026-11-28 11:40:00', 'paid'),
(44, 8,  9,  2, '2026-12-01 14:30:00', 'pending'),
(45, 2,  8,  2, '2026-12-02 12:10:00', 'paid'),
(46, 9,  6,  1, '2026-12-03 18:05:00', 'pending'),
(47, 10, 11, 4, '2026-12-04 10:40:00', 'cancelled'),
(48, 7,  10, 3, '2026-12-05 15:15:00', 'pending');

-- =========================================================
-- 11) ORDER_ITEMS - unit_price is the price at time of sale
--     (order 18 = old PS5 price, orders 42-43 = Black Friday discounts)
-- =========================================================
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1,  2,  1, 38000.00), (1,  20, 2,   450.00),
(2,  7,  1, 27500.00),
(3,  4,  1, 13000.00), (3,  15, 1,  5200.00),
(4,  3,  1,  9500.00), (4,  20, 1,   450.00),
(5,  13, 1,  9800.00), (5,  21, 2,   220.00),
(6,  25, 1, 21000.00),
(7,  28, 1, 24000.00),
(8,  6,  1, 32000.00),
(9,  10, 1, 16500.00), (9,  16, 2,  1400.00),
(10, 23, 2,   450.00), (10, 19, 1,  1500.00),
(11, 9,  1, 52000.00),
(12, 18, 1,  8800.00), (12, 24, 1,  1250.00),
(13, 13, 1,  9800.00),
(14, 7,  1, 27500.00),
(15, 14, 1, 14000.00),
(16, 1,  1, 14500.00), (16, 16, 1,  1400.00),
(17, 8,  1, 24000.00),
(18, 28, 1, 25000.00),
(19, 30, 2,  3000.00),
(20, 24, 2,  1250.00), (20, 3,  1,  9500.00),
(21, 11, 1, 19500.00),
(22, 26, 1, 13500.00),
(23, 17, 1, 17500.00), (23, 21, 3,   220.00),
(24, 5,  1,  7500.00), (24, 16, 1,  1400.00),
(25, 25, 1, 21000.00),
(26, 2,  1, 38000.00),
(27, 3,  2,  9500.00),
(28, 26, 1, 13500.00),
(29, 13, 2,  9800.00), (29, 24, 1,  1250.00),
(30, 4,  1, 13000.00), (30, 23, 1,   450.00),
(31, 6,  1, 32000.00), (31, 30, 1,  3000.00),
(32, 18, 1,  8800.00),
(33, 1,  2, 14500.00),
(34, 28, 1, 24000.00),
(35, 14, 1, 14000.00), (35, 20, 3,   450.00),
(36, 23, 2,   450.00), (36, 13, 1,  9800.00),
(37, 3,  1,  9500.00), (37, 24, 1,  1250.00),
(38, 19, 2,  1500.00), (38, 16, 1,  1400.00),
(39, 9,  1, 52000.00), (39, 13, 1,  9800.00),
(40, 1,  1, 14500.00),
(41, 1,  1, 14500.00),
(42, 26, 2, 12500.00), (42, 28, 1, 22500.00),
(43, 25, 1, 19500.00), (43, 30, 2,  2800.00),
(44, 10, 1, 16500.00),
(45, 2,  1, 38000.00), (45, 23, 1,   450.00),
(46, 6,  1, 32000.00),
(47, 3,  1,  9500.00),
(48, 15, 2,  5200.00);

-- =========================================================
-- 12) PAYMENTS - only for paid orders (pending/cancelled have none)
--     Amount = order total (computed from order_items); method rotates by order_id
--     Order 39 is paid in two installments (card + cash)
-- =========================================================
INSERT INTO payments (order_id, amount, method, payment_date)
SELECT o.order_id,
       SUM(oi.quantity * oi.unit_price),
       ELT(1 + MOD(o.order_id, 3), 'cash', 'card', 'bank_transfer'),
       o.order_date + INTERVAL 3 MINUTE
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'paid' AND o.order_id <> 39
GROUP BY o.order_id, o.order_date;

INSERT INTO payments (order_id, amount, method, payment_date) VALUES
(39, 50000.00, 'card', '2026-11-16 12:28:00'),
(39, 11800.00, 'cash', '2026-11-16 12:35:00');

-- =========================================================
-- 13) REPAIR_TICKETS (12) - technician 16 has none; fee/completed_date NULL when not finished
-- =========================================================
INSERT INTO repair_tickets (ticket_id, customer_id, product_id, technician_id, issue_description, status, fee, received_date, completed_date) VALUES
(1,  1,  2,  13, 'Cracked screen after drop',            'completed',   3200.00, '2026-07-01', '2026-07-05'),
(2,  2,  7,  14, 'Laptop battery drains quickly',        'completed',   1800.00, '2026-07-20', '2026-07-24'),
(3,  3,  4,  15, 'Charging port not working',            'completed',    650.00, '2026-08-10', '2026-08-12'),
(4,  5,  13, 13, 'Left earbud has no sound',             'completed',      0.00, '2026-08-22', '2026-08-25'),
(5,  1,  28, 13, 'Console overheats and shuts down',     'in_progress',   NULL,  '2026-11-10', NULL),
(6,  8,  10, 14, 'Tablet does not turn on',              'completed',      0.00, '2026-09-15', '2026-09-20'),
(7,  9,  9,  13, 'Keyboard keys unresponsive',           'completed',    950.00, '2026-10-05', '2026-10-12'),
(8,  10, 13, 15, 'Noise cancelling stopped working',     'cancelled',     NULL,  '2026-09-30', NULL),
(9,  6,  8,  14, 'Laptop fan making loud noise',         'in_progress',   NULL,  '2026-11-22', NULL),
(10, 4,  3,  15, 'Phone battery swelling',               'completed',    400.00, '2026-11-03', '2026-11-06'),
(11, 7,  6,  15, 'Laptop does not boot',                 'open',          NULL,  '2026-12-04', NULL),
(12, 11, 1,  14, 'Camera blurry',                        'completed',    500.00, '2026-10-18', '2026-10-21');

-- =========================================================
-- Quick checks
-- =========================================================
SELECT 'branches' t, COUNT(*) n FROM branches UNION ALL
SELECT 'categories', COUNT(*) FROM categories UNION ALL
SELECT 'suppliers', COUNT(*) FROM suppliers UNION ALL
SELECT 'employees', COUNT(*) FROM employees UNION ALL
SELECT 'customers', COUNT(*) FROM customers UNION ALL
SELECT 'loyalty_cards', COUNT(*) FROM loyalty_cards UNION ALL
SELECT 'products', COUNT(*) FROM products UNION ALL
SELECT 'product_suppliers', COUNT(*) FROM product_suppliers UNION ALL
SELECT 'branch_stock', COUNT(*) FROM branch_stock UNION ALL
SELECT 'orders', COUNT(*) FROM orders UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items UNION ALL
SELECT 'payments', COUNT(*) FROM payments UNION ALL
SELECT 'repair_tickets', COUNT(*) FROM repair_tickets;

-- =========================================================
-- Integrity tests
-- Every statement below is SUPPOSED to be rejected.
-- Run them one at a time (a script run stops at the first error).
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

-- test[7] (multi-table) -----------------------------------
-- A repair ticket cannot be assigned to a cashier (employee 6 is a cashier).
SELECT employee_id, fname, role FROM employees WHERE employee_id = 6;

INSERT INTO repair_tickets (customer_id, product_id, technician_id, issue_description)
VALUES (1, 2, 6, 'Screen flickers');

-- test[8] (multi-table) -----------------------------------
-- An order cannot be handled by a technician (employee 13 is a technician).
SELECT employee_id, fname, role FROM employees WHERE employee_id = 13;

INSERT INTO orders (customer_id, cashier_id, branch_id)
VALUES (1, 13, 1);

-- test[9] (multi-table) -----------------------------------
-- A cashier cannot sell at another branch (employee 6 works at branch 1, not 2).
SELECT employee_id, fname, branch_id FROM employees WHERE employee_id = 6;

INSERT INTO orders (customer_id, cashier_id, branch_id)
VALUES (1, 6, 2);

-- test[10] (multi-table) ----------------------------------
-- Payments cannot exceed the order total (order 1 is already fully paid).
SELECT order_id, SUM(amount) AS paid FROM payments WHERE order_id = 1 GROUP BY order_id;

INSERT INTO payments (order_id, amount, method)
VALUES (1, 100.00, 'cash');

-- test[11] (multi-table, transaction) ---------------------
-- Selling more than the branch has in stock. Order 40 is at branch 1,
-- which has 15 units of product 1, so 999 units must be rejected and rolled back.
SELECT o.order_id, o.branch_id, bs.quantity AS stock
FROM orders o
JOIN branch_stock bs ON bs.branch_id = o.branch_id AND bs.product_id = 1
WHERE o.order_id = 40;

CALL add_order_item(40, 1, 999);

-- Stock and order items are unchanged after the rejection:
SELECT * FROM branch_stock WHERE branch_id = 1 AND product_id = 1;
SELECT * FROM order_items WHERE order_id = 40;

-- Valid call (works): adds 1 unit to pending order 44 (branch 2) and lowers stock by 1.
-- CALL add_order_item(44, 10, 1);