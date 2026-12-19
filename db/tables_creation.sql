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

DELIMITER //
CREATE TRIGGER ch_employees_manager_id
BEFORE INSERT ON employees 
FOR EACH ROW
BEGIN
    IF NEW.manager_id = NEW.employee_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'an employee cannot be their own manager';
    END IF;
END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER up_employees_manager_id
BEFORE UPDATE ON employees 
FOR EACH ROW
BEGIN
    IF NEW.manager_id = NEW.employee_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'an employee cannot be their own manager';
    END IF;
END //
DELIMITER ;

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

SHOW TABLES;