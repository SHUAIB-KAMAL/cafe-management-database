-- Cafe Management Database
-- SHUAIB JAAFAR ALI KAMAL

PRAGMA foreign_keys = ON; -- SQLite only

-- Tables and view
CREATE TABLE Employee (
emp_id INT PRIMARY KEY,
name VARCHAR(60) NOT NULL,
salary DECIMAL(10,2) NOT NULL CHECK (salary >= 0),
role VARCHAR(30) NOT NULL
);
CREATE TABLE Employee_Phone ( -- multivalued attribute Phone
emp_id INT NOT NULL REFERENCES Employee(emp_id) ON DELETE CASCADE,
phone VARCHAR(20) NOT NULL,
PRIMARY KEY (emp_id, phone)
);
CREATE TABLE Skill (
skill_id INT PRIMARY KEY,
description VARCHAR(100) NOT NULL
);
CREATE TABLE Employee_Skill ( -- Employee Has Skill (M:N)
emp_id INT NOT NULL REFERENCES Employee(emp_id) ON DELETE CASCADE,
skill_id INT NOT NULL REFERENCES Skill(skill_id) ON DELETE CASCADE,
PRIMARY KEY (emp_id, skill_id)
);
CREATE TABLE Shift (
shift_id INT PRIMARY KEY,
shift_date DATE NOT NULL,
start_time TIME NOT NULL,
end_time TIME NOT NULL,
CHECK (end_time > start_time)
);
CREATE TABLE Works_On ( -- Employee Works Shift (M:N)
emp_id INT NOT NULL REFERENCES Employee(emp_id) ON DELETE CASCADE,
shift_id INT NOT NULL REFERENCES Shift(shift_id) ON DELETE CASCADE,
PRIMARY KEY (emp_id, shift_id)
);
CREATE TABLE Customer (
cust_id INT PRIMARY KEY,
name VARCHAR(60) NOT NULL,
phone VARCHAR(20)
);
CREATE TABLE Orders ( -- "ORDER" is a reserved word
order_id INT PRIMARY KEY,
order_date DATE NOT NULL,
cust_id INT REFERENCES Customer(cust_id), -- NULL = walk-in (Places is partial)
emp_id INT NOT NULL REFERENCES Employee(emp_id) -- Serves (total)
);
CREATE TABLE Menu_Item (
item_id INT PRIMARY KEY,
name VARCHAR(60) NOT NULL,
price DECIMAL(8,2) NOT NULL CHECK (price > 0),
category VARCHAR(30) NOT NULL
);
CREATE TABLE Item_Allergen ( -- multivalued attribute Allergens
item_id INT NOT NULL REFERENCES Menu_Item(item_id) ON DELETE CASCADE,
allergen VARCHAR(30) NOT NULL,
PRIMARY KEY (item_id, allergen)
);
CREATE TABLE Order_Item ( -- Order Contains Menu Item (M:N)
order_id INT NOT NULL REFERENCES Orders(order_id) ON DELETE CASCADE,
item_id INT NOT NULL REFERENCES Menu_Item(item_id),
quantity INT NOT NULL CHECK (quantity > 0),
PRIMARY KEY (order_id, item_id)
);
CREATE TABLE Supplier (
sup_id INT PRIMARY KEY,
name VARCHAR(60) NOT NULL,
phone VARCHAR(20)
);
CREATE TABLE Ingredient (
ing_id INT PRIMARY KEY,
name VARCHAR(60) NOT NULL,
stock_qty DECIMAL(10,2) NOT NULL CHECK (stock_qty >= 0),
sup_id INT NOT NULL REFERENCES Supplier(sup_id) -- Supplies (total)
);
CREATE TABLE Item_Ingredient ( -- Menu Item Uses Ingredient (M:N)
item_id INT NOT NULL REFERENCES Menu_Item(item_id) ON DELETE CASCADE,
ing_id INT NOT NULL REFERENCES Ingredient(ing_id),
qty_needed DECIMAL(8,2) NOT NULL CHECK (qty_needed > 0),
PRIMARY KEY (item_id, ing_id)
);
CREATE VIEW Order_Total AS -- derived attribute Total
SELECT oi.order_id, SUM(oi.quantity * m.price) AS total
FROM Order_Item oi JOIN Menu_Item m ON m.item_id = oi.item_id
GROUP BY oi.order_id;

-- Sample data
INSERT INTO Employee VALUES (1,'Sara Malik',3200,'Manager'),(2,'Omar Khan',2400,'Barista'),
(3,'Lina Haddad',2400,'Barista'),(4,'Yusuf Ali',2100,'Cashier'),(5,'Mia Chen',2200,'Baker');
INSERT INTO Employee_Phone VALUES (1,'0501110001'),(1,'0501110002'),(2,'0502220001');
INSERT INTO Skill VALUES (1,'Barista'),(2,'Cashier'),(3,'Baking'),(4,'Latte art');
INSERT INTO Employee_Skill VALUES (1,2),(2,1),(2,4),(3,1),(4,2),(5,3);
INSERT INTO Shift VALUES (1,'2026-10-19','07:00','15:00'),(2,'2026-10-19','15:00','22:00'),
(3,'2026-10-20','07:00','15:00');
INSERT INTO Works_On VALUES (1,1),(2,1),(5,1),(3,2),(4,2),(1,3),(2,3);
INSERT INTO Customer VALUES (1,'Hana Saleh','0503330001'),(2,'Ali Reza','0503330002');
INSERT INTO Menu_Item VALUES (1,'Cappuccino',4.50,'Coffee'),(2,'Croissant',3.00,'Bakery'),
(3,'Iced Latte',5.00,'Coffee'),(4,'Cheesecake',6.50,'Dessert');
INSERT INTO Item_Allergen VALUES (1,'Milk'),(2,'Gluten'),(2,'Milk'),(4,'Milk'),(4,'Gluten');
INSERT INTO Supplier VALUES (1,'Roast & Co','0504440001'),(2,'Fresh Dairy Ltd','0504440002');
INSERT INTO Ingredient VALUES (1,'Coffee beans',25,1),(2,'Milk',6,2),(3,'Flour',40,2),(4,'Cream cheese',4,2);
INSERT INTO Item_Ingredient VALUES (1,1,0.02),(1,2,0.20),(3,1,0.02),(3,2,0.25),(2,3,0.10),(4,4,0.15);
INSERT INTO Orders VALUES (1,'2026-10-19',1,4),(2,'2026-10-19',NULL,4),(3,'2026-10-20',2,2);
INSERT INTO Order_Item VALUES (1,1,2),(1,2,1),(2,3,1),(3,4,2),(3,1,1);

-- Queries

-- Q1. Who is working on a given date?
SELECT e.name, e.role, s.start_time, s.end_time
FROM Employee e
JOIN Works_On w ON w.emp_id = e.emp_id
JOIN Shift s ON s.shift_id = w.shift_id
WHERE s.shift_date = '2026-10-19'
ORDER BY s.start_time;

-- Q2. Number of shifts per employee (staff scheduling).
SELECT e.emp_id, e.name, COUNT(w.shift_id) AS shifts
FROM Employee e LEFT JOIN Works_On w ON w.emp_id = e.emp_id
GROUP BY e.emp_id, e.name
ORDER BY shifts DESC;

-- Q3. Payroll summary per role.
SELECT role, COUNT(*) AS staff, SUM(salary) AS total_salary, AVG(salary) AS avg_salary
FROM Employee GROUP BY role;

-- Q4. Employees who have the Barista skill.
SELECT e.name
FROM Employee e
JOIN Employee_Skill es ON es.emp_id = e.emp_id
JOIN Skill k ON k.skill_id = es.skill_id
WHERE k.description = 'Barista';

-- Q5. Daily sales (uses the derived Total).
SELECT o.order_date, COUNT(*) AS orders, SUM(t.total) AS sales
FROM Orders o JOIN Order_Total t ON t.order_id = o.order_id
GROUP BY o.order_date ORDER BY o.order_date;

-- Q6. Best-selling menu items.
SELECT m.name, SUM(oi.quantity) AS sold
FROM Menu_Item m JOIN Order_Item oi ON oi.item_id = m.item_id
GROUP BY m.item_id, m.name ORDER BY sold DESC LIMIT 3;

-- Q7. Orders served per employee.
SELECT e.name, COUNT(o.order_id) AS orders_served
FROM Employee e LEFT JOIN Orders o ON o.emp_id = e.emp_id
GROUP BY e.emp_id, e.name ORDER BY orders_served DESC;

-- Q8. Low-stock ingredients and who to call.
SELECT i.name, i.stock_qty, s.name AS supplier, s.phone
FROM Ingredient i JOIN Supplier s ON s.sup_id = i.sup_id
WHERE i.stock_qty < 10 ORDER BY i.stock_qty;
