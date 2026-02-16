# 📊 B2B E-Commerce Sales Analysis & Dashboard

Complete end-to-end data analytics project featuring data cleaning, SQL analysis, and interactive Power BI dashboards for wholesale business insights.


## 🎯 Project Overview
This project analyzes **400,000+** transaction records from a UK-based wholesale & retail company, demonstrating the complete data analytics lifecycle from raw data to actionable insights.

## 💡 Key Insights at a Glance

- **$8.27M** total net revenue
- **4,362 unique customers** with **65.27%** retention rate
- **82.3%** revenue from **UK market**
- **5.40%** return rate ($472K in returns)
- **Top 10** customers generate **16%** of total revenue

## 🛠 Tech Stack

- **Python 3.13 & Pandas** - Data cleaning
- **MySQL 8.0** - Database & analysis
- **Power BI** - Interactive dashboards
- **Jupyter Notebook** - Documentation

## 📁 Project Structure
**The project includes:**

- Cleaning.ipynb - Python data cleaning pipeline
- Schema_structure.sql - Star schema database design
- Analysis.sql - Business intelligence queries
- B2B_Wholesale_Growth_Analysis.pbix - Power BI dashboard
- Dashboard screenshots showing Sales Overview and Customer Insights

##  Database Schema

### Entity-Relationship Diagram
```
┌──────────────────┐          ┌──────────────────┐
│  customer_dim    │          │  product_dim     │
├──────────────────┤          ├──────────────────┤
│ customer_id (PK) │          │ stock_code (PK)  │
│ country          │          │ description      │
└────────┬─────────┘          └────────┬─────────┘
         │                             │
         │                             │
         │       ┌──────────────────┐  │
         └───────┤  transactions    ├──┘
                 ├──────────────────┤
                 │ invoice_no       │
                 │ invoice_date     │
                 │ stock_code (FK)  │
                 │ customer_id (FK) │
                 │ quantity         │
                 │ unit_price       │
                 └──────────────────┘

```
## 🔄 Data Pipeline

- **Data Cleaning (Python)** → Removed duplicates, handled nulls, standardized formats
- **Database Design (MySQL)** → Created star schema with customer_dim, product_dim, transactions
- **Analysis (SQL)** → Revenue, customer, and product analytics
- **Visualization (Power BI)** → Interactive dashboard

## 🔍 SQL Analysis Queries

### 1. Creating Optimized View
```sql
-- Creating a Virtual table that filters out non-essential Charges, discounts etc.
-- Using this table, we can avoid joining the tables everytime we want an insight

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
LEFT JOIN customer_dim c ON t.customer_id = c.customer_id
LEFT JOIN product_dim p ON t.stock_code = p.stock_code
WHERE t.stock_code NOT IN('M','C2','POST','PADS','D','DOT','CRUK','BANK CHARGES');
```

### 2. Net Revenue Analysis
```sql
-- Finding the Net Revenue of the Company
SELECT SUM(quantity * unit_price) AS net_revenue
FROM sales_cleaned;

-- Result: $8.27 Million
```

### 3. Monthly Sales Trend
```sql
-- Monthly Sales Analysis
SELECT 
    DATE_FORMAT(invoice_date, '%b-%Y') AS month_year,
    COUNT(DISTINCT invoice_no) AS total_orders,
    SUM(quantity * unit_price) AS monthly_revenue
FROM sales_cleaned
GROUP BY month_year, YEAR(invoice_date), MONTH(invoice_date)
ORDER BY YEAR(invoice_date), MONTH(invoice_date);

-- Insight: Revenue surged 81% from August to a $1.11M peak in November
```

### 4. Return Loss Analysis
```sql
-- Finding how much money the Company lost on returns
SELECT 
    SUM(CASE WHEN quantity > 0 THEN quantity * unit_price ELSE 0 END) AS gross_revenue,
    SUM(quantity * unit_price) AS net_revenue,
    SUM(CASE WHEN quantity < 0 THEN ABS(quantity * unit_price) ELSE 0 END) AS revenue_loss_on_returns,
    ROUND(
        SUM(CASE WHEN quantity < 0 THEN ABS(quantity * unit_price) ELSE 0 END) * 100.0 / 
        SUM(CASE WHEN quantity > 0 THEN quantity * unit_price ELSE 0 END), 2
    ) AS return_rate
FROM sales_cleaned;

-- Results:
-- Gross Revenue: $8.73M
-- Net Revenue: $8.27M
-- Return Loss: $472K (5.4% return rate)
```

### 5. Product-wise Return Analysis
```sql
-- Product-wise Return Loss Analysis
SELECT 
    p.description AS product,
    ABS(SUM((quantity * unit_price))) AS revenue_loss_on_returns,
    ROUND(100.0 * (ABS(SUM((quantity * unit_price))) / 
    (SELECT ABS(SUM(quantity * unit_price)) 
     FROM transactions 
     WHERE quantity < 0 
     AND stock_code NOT IN('M','C2','POST','PADS','D','DOT','CRUK','BANK CHARGES'))),2) AS return_rate
FROM transactions t
LEFT JOIN product_dim p ON t.stock_code = p.stock_code
WHERE t.quantity < 0 
AND t.stock_code NOT IN('M','C2','POST','PADS','D','DOT','CRUK','BANK CHARGES')
GROUP BY p.description
ORDER BY revenue_loss_on_returns DESC
LIMIT 5;

-- Key Findings:
-- - Two products account for 52% of all return losses ($246k)
-- - "Paper Craft, Little Birdie" alone drives 35.7% of returns
-- - Fixing issues with just two products would reclaim 50%+ of lost revenue
```

### 6. Top Revenue-Generating Products
```sql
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

-- Top Product: Regency Cakestand 3 Tier ($132,567 - 1.6% of total revenue)
```

### 7. Average Order Value (AOV)
```sql
-- Finding the Average Order Value
SELECT 
    ROUND(SUM(quantity * unit_price) /  
    (SELECT COUNT(DISTINCT invoice_no) FROM sales_cleaned),2) AS aov
FROM sales_cleaned;

-- Result: $379.41
```

### 8. Geographic Market Analysis
```sql
-- Top 5 Countries by Net Revenue and Market Share
SELECT 
    country,
    SUM(quantity * unit_price) AS net_revenue,
    ROUND(100.0 * SUM(quantity * unit_price) /
    (SELECT SUM(quantity * unit_price) FROM sales_cleaned),2) market_share_perc
FROM sales_cleaned
GROUP BY country
ORDER BY net_revenue DESC
LIMIT 5;

-- Key Insight:
-- - United Kingdom: 82.3% of total revenue ($6.8M)
-- - Top 5 countries: 93.3% of company's total revenue
```

### 9. High-Value Customer Identification
```sql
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

-- Key Finding:
-- - Top 10 customers = $1.37M revenue
-- - 0.2% of customers generate 16% of total revenue
```

### 10. Customer Lifetime Value (CLV)
```sql
-- Finding Customer Lifetime Value
WITH customer_metrics AS (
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
    END AS category
FROM customer_metrics;
```

### 11. Customer Retention & Churn Analysis
```sql
-- Customer Retention and Churn Analysis
WITH CTE AS (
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
    ROUND(COUNT(CASE WHEN frequency > 1 THEN 1 END) * 100.0 / 
          COUNT(DISTINCT customer_id),2) AS retention_rate,
    100 - ROUND(COUNT(CASE WHEN frequency > 1 THEN 1 END) * 100.0 / 
                COUNT(DISTINCT customer_id),2) AS churn_rate
FROM CTE;

-- Result: 65.27% retention rate
```

---

## 📊 Power BI Dashboard

### Dashboard 1: Sales Performance Overview

![Sales Overview](/Visuals/Sales_overview.PNG)

**KPIs:**
- Total Net Revenue: $8.27M
- Total Units Sold: 4.87M
- Average Order Value: $379.41
- Product Return Rate: 5.40%

**Visualizations:**
1. **Monthly Revenue Trend** - Line chart showing seasonal patterns
2. **Global Markets** - Geographic heat map of revenue distribution
3. **Top 5 Best Selling Products** - Horizontal bar chart

### Dashboard 2: Customer Insights & Behavior

![Customer Insights](/Visuals/Customer_insights.PNG)

**KPIs:**
- Total Unique Customers: 4,362
- Customer Lifetime Value: $1,895
- Retention Rate: 65.27%

**Visualizations:**
1. **Top 5 Customers by Revenue** - Bar chart showing VIP customers
2. **Customer Distribution by Loyalty Segment** - Pie chart with 4 categories
   - Frequent Customers: 45.12%
   - One-time Customers: 30.42%
   - Loyal Customers: 14.14%
   - VIP Customers: 10.32%

**Key Features:**
- Interactive filtering by date, country, and product
- Drill-down capabilities for detailed analysis
- Customer segmentation filters
- Retention trend analysis

---

## 📈 Key Findings
### Revenue Opportunities:

Geographic diversification needed **(82% UK dependency)**
Two products account for **52%** of return losses
VIP customer segment drives disproportionate revenue

### Market Distribution
- **UK Market Dominance:** 82.3% of total revenue ($6.8M)
- **Top 5 Markets:** Account for 93.3% of total revenue
- **Geographic Reach:** 37+ countries served

### Customer Insights:

- **45%** frequent customers
-  **30%** one-time buyers
- **$1,895** average customer lifetime value
- Strong November seasonality **(81% growth Aug-Nov)**

### Product Performance:

**Top product:** Regency Cakestand 3 Tier **($132K revenue)**
4.87M total units sold
Opportunity to reduce $472K in returns.

## 🙏 Acknowledgments

- Dataset source: UCI Machine Learning Repository
- Inspiration: Real-world B2B analytics challenges
- Tools: Python, MySQL, Power BI communities