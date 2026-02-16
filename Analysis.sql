USE e_commerce; -- Using the e_commerce database

/*
- Creating a Virtual table that filters out non-essential Charges, discounts etc.
- Using this table, we can avoid joining the tables everytime we want an insight
*/

DROP VIEW IF EXISTS sales_cleaned;
CREATE VIEW sales_cleaned AS
SELECT 
    t.invoice_no,
    t.invoice_date,
    t.stock_code,
    p.description,
    t.customer_id,
    c.country,
    t.quantity,
    t.unit_price
FROM transactions t
LEFT JOIN customer_dim c ON
    t.customer_id = c.customer_id
LEFT JOIN product_dim p ON
    t.stock_code = p.stock_code
WHERE 
    t.stock_code NOT IN('M','C2','POST','PADS','D','DOT','CRUK','BANK CHARGES'); -- filters out non-essential charges for analysis



-- Finding the Net Revenue of the Company --

SELECT SUM(quantity * unit_price) AS net_revenue
FROM sales_cleaned;

-- The Company has a Net Revenue of around 8.27 Million ($USD)



-- Monthly Sales Analysis

SELECT 
    DATE_FORMAT(invoice_date, '%b-%Y') AS month_year,
    COUNT(DISTINCT invoice_no) AS total_orders,
    SUM(quantity * unit_price) AS monthly_revenue
FROM sales_cleaned
GROUP BY month_year, YEAR(invoice_date), MONTH(invoice_date)
ORDER BY YEAR(invoice_date), MONTH(invoice_date);

-- Revenue surged 81% from August to a $1.11M peak in November, driven by massive transaction volume rather than higher prices.




-- Finding how much money the Company lost on returns --

SELECT 
    SUM(CASE WHEN quantity > 0 THEN quantity * unit_price ELSE 0 END) AS gross_revenue,
    SUM(quantity * unit_price) AS net_revenue,
    SUM(CASE WHEN quantity < 0 THEN ABS(quantity * unit_price) ELSE 0 END) AS revenue_loss_on_returns,
    ROUND(
        SUM(CASE WHEN quantity < 0 THEN ABS(quantity * unit_price) ELSE 0 END) * 100.0 / 
        SUM(CASE WHEN quantity > 0 THEN quantity * unit_price ELSE 0 END), 2
    ) AS return_rate
FROM sales_cleaned;

/*
- The company generated $8.73M in gross revenue, retaining a strong net revenue of $8.27M.
- Approximately $472k was lost to returns and cancellations, representing a 5.4% return rate.
*/



-- Product-wise Return Loss Analysis

SELECT 
    p.description AS product,
    ABS(SUM((quantity * unit_price))) AS revenue_loss_on_returns,
    ROUND(100.0 * (ABS(SUM((quantity * unit_price))) / 
    (SELECT ABS(SUM(quantity * unit_price)) FROM transactions WHERE quantity < 0 AND stock_code NOT IN('M','C2','POST','PADS','D','DOT','CRUK','BANK CHARGES'))),2) AS return_rate
FROM transactions t
LEFT JOIN product_dim p ON
    t.stock_code = p.stock_code
WHERE t.quantity < 0 AND t.stock_code NOT IN('M','C2','POST','PADS','D','DOT','CRUK','BANK CHARGES')
GROUP BY p.description
ORDER BY revenue_loss_on_returns DESC
LIMIT 5;

/*
- Two products account for over 52% of all return losses ($246k).

- Paper Craft, Little Birdie" alone drives 35.7% of returns, likely due to a single bulk cancellation.

- Most top items show healthy, low return rates (~1.4%), indicating high general product quality.

- Fixing issues with just two products would reclaim over 50% of lost revenue.
*/



-- Top 5 Products by Net Revenue


SELECT 
    description AS product,
    SUM(quantity * unit_price) AS net_revenue,
    ROUND(100.0 * SUM(quantity * unit_price) / 
    (SELECT SUM(quantity * unit_price) FROM sales_cleaned),2) revenue_margin
FROM sales_cleaned
GROUP BY description
ORDER BY net_revenue DESC
LIMIT 5;

-- The Regency Cakestand 3 Tier generates the most revenue ($132,567), contributing 1.6% to the total company revenue.



-- Finding the Average Order Value(AOV)

SELECT 
    ROUND(SUM(quantity * unit_price) /  
    (SELECT COUNT(DISTINCT invoice_no) FROM sales_cleaned),2) AS aov
FROM sales_cleaned;

-- The company has an AOV of nearly $380


-- Top 5 Countries by Net Revenue and Percentage of Total Market Share

SELECT 
    country,
    SUM(quantity * unit_price) AS net_revenue,
    ROUND(100.0 * SUM(quantity * unit_price) /
    (SELECT SUM(quantity * unit_price) FROM sales_cleaned),2) market_share_perc
FROM sales_cleaned
GROUP BY country
ORDER BY net_revenue DESC
LIMIT 5;

/*
- The United Kingdom dominates the  market, accounting for 82.3% of total net revenue ($6.8M).
- These five countries combined represent approximately 93.3% of the company's total revenue.
*/


-- Identifying High-Value Customers


SELECT 
    customer_id,
    country,
    SUM(quantity * unit_price) AS net_revenue,
    ROUND(100.0 * (SUM(quantity * unit_price) /
    (SELECT SUM(quantity * unit_price) FROM sales_cleaned)),2) AS revenue_dist_perc,
    COUNT(DISTINCT invoice_no) AS total_orders
FROM sales_cleaned
GROUP BY customer_id, country
ORDER BY net_revenue DESC
LIMIT 10;

/*
- The Top 10 customers alone account for approximately $1.37M of the total company revenue.
- 0.2% of Customers generate 16% of the total revenue.
*/



-- Finding Customer Lifetime Value(CLV)

WITH customer_metrics AS
(
SELECT 
    customer_id,
    ROUND(SUM(quantity * unit_price) / COUNT(DISTINCT invoice_no),2) AS aov,
    COUNT(DISTINCT invoice_no) AS frequency,
    ROUND((DATEDIFF(MAX(invoice_date), MIN(invoice_date)) + 1) / 365.0 ,3) AS life_span
FROM sales_cleaned
WHERE quantity > 0
GROUP BY customer_id
)
SELECT 
    *,
    ROUND((aov * frequency * life_span),2) AS clv,
    CASE
        WHEN life_span > 0.75 AND frequency > 5 THEN 'Loyal Customer'
        WHEN life_span < 0.1 AND aov > 500 THEN 'New High Spender'
        WHEN frequency = 1 THEN 'One Time Buyer'
        ELSE 'Regular Customer'
    END AS 'Category'
FROM customer_metrics;



-- Customer Retention and Churn Analysis

WITH CTE AS
(
SELECT 
    customer_id,
    COUNT(DISTINCT invoice_no) AS frequency
FROM sales_cleaned
WHERE quantity > 0 
GROUP BY customer_id   
)
SELECT 
    COUNT(CASE WHEN frequency > 1 THEN 1 END) AS returned_customers,
    COUNT(DISTINCT customer_id) AS total_customers,
    ROUND(COUNT(CASE WHEN frequency > 1 THEN 1 END) * 100.0 / COUNT(DISTINCT customer_id),2) AS retention_rate,
    100 - ROUND(COUNT(CASE WHEN frequency > 1 THEN 1 END) * 100.0 / COUNT(DISTINCT customer_id),2) AS churn_rate
FROM CTE;



