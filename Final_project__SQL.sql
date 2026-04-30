-- Подготовка базы к работе!
USE data_analysis_project;
CREATE TABLE customer_info (
    Id_client INT PRIMARY KEY,
    Total_amount DECIMAL(15,2),
    Gender VARCHAR(5),
    Age INT,
    Count_city INT,
    Response_communication INT,
    Communication_3month INT,
    Tenure INT
);
CREATE TABLE transactions (
    date_new DATE,
    Id_check INT,
    ID_client INT,
    Count_products DECIMAL(10,3),
    Sum_payment DECIMAL(10,2)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/customers_ready_mysql.csv'
INTO TABLE customer_info
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 ROWS
(Id_client, Total_amount, Gender, @vage, Count_city, Response_communication, Communication_3month, Tenure)
SET Age = NULLIF(@vage, '');
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/transactions_ready_mysql.csv'
INTO TABLE transactions
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 ROWS;
-- Выполнение задач
DROP TABLE IF EXISTS report_task1;
CREATE TABLE report_task1 AS
SELECT 
    ID_client,
    COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) AS active_months,
    SUM(Sum_payment) AS total_sum,
    COUNT(DISTINCT Id_check) AS total_checks,
    COUNT(*) AS total_ops
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY ID_client
HAVING active_months = 12;
SELECT 
    ID_client,
    total_sum / total_checks AS avg_check,          
    total_sum / 12 AS avg_monthly_spending,        
    total_ops AS total_operations_count            
FROM report_task1;
USE data_analysis_project;
SET @year_sum = (SELECT SUM(Sum_payment) FROM transactions);
SET @year_ops = (SELECT COUNT(*) FROM transactions);
DROP TEMPORARY TABLE IF EXISTS monthly_totals_helper;
CREATE TEMPORARY TABLE monthly_totals_helper AS
SELECT 
    DATE_FORMAT(date_new, '%Y-%m') AS month_yr,
    SUM(Sum_payment) AS total_m_sum,
    COUNT(*) AS total_m_ops
FROM transactions
GROUP BY DATE_FORMAT(date_new, '%Y-%m');
SELECT 
    DATE_FORMAT(t.date_new, '%Y-%m') AS month_yr,
    SUM(t.Sum_payment) / COUNT(DISTINCT t.Id_check) AS avg_check_monthly,
    COUNT(t.Id_check) / COUNT(DISTINCT t.ID_client) AS avg_ops_per_client,
    COUNT(DISTINCT t.ID_client) AS active_clients,
    COUNT(*) / @year_ops AS share_of_annual_ops,
    SUM(t.Sum_payment) / @year_sum AS share_of_annual_sum,
    IFNULL(c.Gender, 'NA') AS Gender,
    COUNT(*) / h.total_m_ops AS gender_ops_ratio,
    SUM(t.Sum_payment) / h.total_m_sum AS gender_spending_share
FROM transactions t
LEFT JOIN customer_info c ON t.ID_client = c.Id_client
JOIN monthly_totals_helper h ON DATE_FORMAT(t.date_new, '%Y-%m') = h.month_yr
GROUP BY DATE_FORMAT(t.date_new, '%Y-%m'), IFNULL(c.Gender, 'NA'), h.total_m_ops, h.total_m_sum
ORDER BY month_yr, Gender;
USE data_analysis_project;
DROP TABLE IF EXISTS report_age_base;
CREATE TABLE report_age_base AS
SELECT 
    CASE 
        WHEN c.Age IS NULL THEN 'NA'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
    END AS age_group,
    t.Sum_payment,
    t.Id_check,
    CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter
FROM transactions t
LEFT JOIN customer_info c ON t.ID_client = c.Id_client;
DROP TEMPORARY TABLE IF EXISTS quarter_totals_helper;
CREATE TEMPORARY TABLE quarter_totals_helper AS
SELECT 
    quarter,
    SUM(Sum_payment) AS total_q_sum,
    COUNT(*) AS total_q_ops
FROM report_age_base
GROUP BY quarter;
SELECT 
    r.quarter,
    r.age_group,
    SUM(r.Sum_payment) / COUNT(DISTINCT r.Id_check) AS avg_check_q,
    COUNT(*) / qh.total_q_ops AS ops_pct_in_q,
    SUM(r.Sum_payment) / qh.total_q_sum AS sum_pct_in_q
FROM report_age_base r
JOIN quarter_totals_helper qh ON r.quarter = qh.quarter
GROUP BY r.quarter, r.age_group, qh.total_q_ops, qh.total_q_sum
ORDER BY r.quarter, r.age_group;