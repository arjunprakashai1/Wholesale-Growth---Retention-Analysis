-- Creating a new database 

DROP DATABASE IF EXISTS e_commerce;
CREATE DATABASE e_commerce; 
USE e_commerce;

-- Creating customer_dim table with customer_id as Primary Key

CREATE TABLE customer_dim(
	customer_id INT PRIMARY KEY,
    country VARCHAR(50));
    
-- Creating product_dim table with stock_code as Primary Key

CREATE TABLE product_dim(
	stock_code VARCHAR(20) PRIMARY KEY,
    description VARCHAR(255));

-- Creating the transactions table which will contain all the sales data

CREATE TABLE transactions(
	invoice_no VARCHAR(20), -- since some invoice_no has the letter 'C' (returned items) in it, we use VARCHAR
    invoice_date DATETIME,
    stock_code VARCHAR(20),
    customer_id INT,
    quantity INT,
    unit_price DECIMAL(10,2),
    FOREIGN KEY (stock_code) REFERENCES product_dim(stock_code), -- establishing relationship between product_dim table
    FOREIGN KEY (customer_id) REFERENCES customer_dim(customer_id)); -- establishing relationship between customer_dim table

/* 
- Load the customer_dim and product_dim data using import wizard
- Since transaction data has over 4 lakh records, using import wizard is not the best or fastest way
- For this we use LOAD DATA INFILE method, which is way faster
*/

-- Finding the secured file location for pasting the transaction.csv file
SHOW VARIABLES LIKE "secure_file_priv"; -- go to the file path and save the transactions.csv file there

-- Loading data into transactions table using LOAD DATA INFILE method
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/transactions.csv'
INTO TABLE transactions
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

-- Thus the schema structure is complete --
    
    
