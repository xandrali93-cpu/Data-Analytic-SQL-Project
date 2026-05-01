-- Подготовка базы к работе!
USE data_analysis_project;

DROP TABLE IF EXISTS customer_info;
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

DROP TABLE IF EXISTS transactions;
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


-- ЗАДАЧА 1: Клиенты с непрерывной историей
DROP TABLE IF EXISTS report_task1;

CREATE TABLE report_task1 AS
WITH client_monthly_activity AS (
    SELECT 
        ID_client,
        COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) AS active_months,
        TIMESTAMPDIFF(MONTH, MIN(date_new), MAX(date_new)) AS history_span_months,
        SUM(Sum_payment) AS total_sum,
        COUNT(DISTINCT Id_check) AS total_checks,
        COUNT(*) AS total_ops
    FROM transactions
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
    GROUP BY ID_client
)
SELECT 
    ID_client,
    ROUND(total_sum / total_checks, 2) AS avg_check,          
    ROUND(total_sum / active_months, 2) AS avg_monthly_spending,       
    total_ops AS total_operations_count            
FROM client_monthly_activity
WHERE active_months = 12 AND history_span_months = 11;



-- ЗАДАЧА 2: Ежемесячные метрики и доли с учетом пола
WITH MonthlyBase AS (
    SELECT 
        DATE_FORMAT(t.date_new, '%Y-%m') AS month_yr,
        IFNULL(c.Gender, 'NA') AS Gender,
        SUM(t.Sum_payment) AS gender_m_sum,
        COUNT(DISTINCT t.Id_check) AS gender_m_checks,
        COUNT(DISTINCT t.ID_client) AS gender_m_clients,
        COUNT(*) AS gender_m_ops
    FROM transactions t
    LEFT JOIN customer_info c ON t.ID_client = c.Id_client
    GROUP BY DATE_FORMAT(t.date_new, '%Y-%m'), IFNULL(c.Gender, 'NA')
),
EnrichedMonthly AS (
    SELECT 
        month_yr,
        Gender,
        gender_m_sum,
        gender_m_checks,
        gender_m_clients,
        gender_m_ops,
        SUM(gender_m_sum) OVER (PARTITION BY month_yr) AS total_m_sum,
        SUM(gender_m_ops) OVER (PARTITION BY month_yr) AS total_m_ops,
        SUM(gender_m_sum) OVER () AS total_y_sum,
        SUM(gender_m_ops) OVER () AS total_y_ops
    FROM MonthlyBase
)
SELECT 
    month_yr,
    ROUND(total_m_sum / SUM(gender_m_checks) OVER(PARTITION BY month_yr), 2) AS avg_check_monthly,
    ROUND(total_m_ops / SUM(gender_m_clients) OVER(PARTITION BY month_yr), 2) AS avg_ops_per_client,
    SUM(gender_m_clients) OVER(PARTITION BY month_yr) AS active_clients,
    ROUND(total_m_ops / total_y_ops, 4) AS share_of_annual_ops,
    ROUND(total_m_sum / total_y_sum, 4) AS share_of_annual_sum,
    Gender,
    ROUND(gender_m_ops / total_m_ops, 4) AS gender_ops_ratio,
    ROUND(gender_m_sum / total_m_sum, 4) AS gender_spending_share
FROM EnrichedMonthly
ORDER BY month_yr, Gender;

--ЗАДАЧА 3: Возрастные группы и кварталы
DROP TABLE IF EXISTS report_age_base;

CREATE TABLE report_age_base AS
WITH AgeQuarterBase AS (
    SELECT 
        CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter,
        CASE 
            WHEN c.Age IS NULL THEN 'NA'
            ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
        END AS age_group,
        SUM(t.Sum_payment) AS group_q_sum,
        COUNT(DISTINCT t.Id_check) AS group_q_checks,
        COUNT(*) AS group_q_ops
    FROM transactions t
    LEFT JOIN customer_info c ON t.ID_client = c.Id_client
    GROUP BY 
        CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)),
        CASE 
            WHEN c.Age IS NULL THEN 'NA'
            ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
        END
)
SELECT 
    quarter,
    age_group,
    ROUND(group_q_sum / group_q_checks, 2) AS avg_check_q,
    ROUND(group_q_ops / SUM(group_q_ops) OVER (PARTITION BY quarter), 4) AS ops_pct_in_q,
    ROUND(group_q_sum / SUM(group_q_sum) OVER (PARTITION BY quarter), 4) AS sum_pct_in_q
FROM AgeQuarterBase
ORDER BY quarter, age_group;
