CREATE DATABASE ecommerce;
USE ecommerce;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    address TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10,2) DEFAULT 0,
    status ENUM('Pending', 'Completed', 'Cancelled') DEFAULT 'Pending',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE
);

CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    price DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE inventory (
    product_id INT PRIMARY KEY,
    stock_quantity INT NOT NULL CHECK (stock_quantity >= 0),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
);

CREATE TABLE payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    amount DECIMAL(10,2) NOT NULL,
    payment_method ENUM('Credit Card', 'PayPal', 'Bank Transfer', 'Cash') NOT NULL,
    status ENUM('Pending', 'Completed', 'Failed') DEFAULT 'Pending',
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
);

INSERT INTO customers (name, email, phone, address) VALUES
('Nguyen Van A', 'nguyenvana@email.com', '0901234567', 'Ha Noi'),
('Tran Thi B', 'tranthib@email.com', '0912345678', 'Ho Chi Minh');

INSERT INTO products (name, price, description) VALUES
('Laptop Dell', 15000000, 'Laptop Dell Inspiron 15'),
('Mouse Logitech', 500000, 'Chuot khong day Logitech'),
('Keyboard Mechanical', 1200000, 'Ban phim co RGB');

INSERT INTO inventory (product_id, stock_quantity) VALUES
(1, 10),
(2, 50),
(3, 20);

INSERT INTO orders (customer_id, total_amount, status) VALUES
(1, 0, 'Pending'),
(2, 0, 'Completed');

DELIMITER $$
CREATE TRIGGER before_insert_order_items
BEFORE INSERT ON order_items
FOR EACH ROW
BEGIN
    DECLARE v_stock INT;
    SELECT stock_quantity INTO v_stock FROM inventory WHERE product_id = NEW.product_id;
    IF v_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong du hang trong kho!';
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER after_insert_order_items
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
    UPDATE orders
    SET total_amount = (
        SELECT SUM(quantity * price) FROM order_items WHERE order_id = NEW.order_id
    )
    WHERE order_id = NEW.order_id;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER before_update_order_items
BEFORE UPDATE ON order_items
FOR EACH ROW
BEGIN
    DECLARE v_stock INT;
    DECLARE v_diff INT;
    SELECT stock_quantity INTO v_stock FROM inventory WHERE product_id = NEW.product_id;
    SET v_diff = NEW.quantity - OLD.quantity;
    IF v_stock < v_diff THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong du hang trong kho de cap nhat!';
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER after_update_order_items
AFTER UPDATE ON order_items
FOR EACH ROW
BEGIN
    UPDATE orders
    SET total_amount = (
        SELECT SUM(quantity * price) FROM order_items WHERE order_id = NEW.order_id
    )
    WHERE order_id = NEW.order_id;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER before_delete_orders
BEFORE DELETE ON orders
FOR EACH ROW
BEGIN
    IF OLD.status = 'Completed' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong the xoa don hang da hoan thanh!';
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER after_delete_order_items
AFTER DELETE ON order_items
FOR EACH ROW
BEGIN
    UPDATE inventory
    SET stock_quantity = stock_quantity + OLD.quantity
    WHERE product_id = OLD.product_id;
END$$
DELIMITER ;

INSERT INTO order_items (order_id, product_id, quantity, price) VALUES (1, 1, 2, 15000000);
SELECT * FROM orders WHERE order_id = 1;

UPDATE order_items SET quantity = 3 WHERE order_item_id = 1;
SELECT * FROM orders WHERE order_id = 1;

DELETE FROM order_items WHERE order_item_id = 1;
SELECT stock_quantity FROM inventory WHERE product_id = 1;

DELETE FROM orders WHERE order_id = 2;

DROP TRIGGER IF EXISTS before_insert_order_items;
DROP TRIGGER IF EXISTS after_insert_order_items;
DROP TRIGGER IF EXISTS before_update_order_items;
DROP TRIGGER IF EXISTS after_update_order_items;
DROP TRIGGER IF EXISTS before_delete_orders;
DROP TRIGGER IF EXISTS after_delete_order_items;