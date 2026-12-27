-- LOGI-INTEL INDIA | MySQL 8.0 setup
-- Run this script first to create the database, staging tables, dimensions and fact tables.
-- Import the three cleaned CSV files into the matching stg_* tables using
-- MySQL Workbench > Table Data Import Wizard. Then run the separate load script
-- (to be provided after import checks).
--
-- IMPORTANT:
-- 1. Confirm measurement units from official source metadata before labelling dashboard measures.
-- 2. Keep NULLs as NULL; do not replace missing values with zero.
-- 3. Do not run a PostgreSQL version of this script.

CREATE DATABASE IF NOT EXISTS logi_intel_india
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE logi_intel_india;

-- DIMENSIONS
CREATE TABLE IF NOT EXISTS dim_port (
    port_id BIGINT NOT NULL AUTO_INCREMENT,
    port_name VARCHAR(150) NOT NULL,
    port_type ENUM('Major','Non-major') NOT NULL,
    state_or_region VARCHAR(150) NULL,
    is_combined_port BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (port_id),
    UNIQUE KEY uq_dim_port_name (port_name)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dim_state (
    state_id BIGINT NOT NULL AUTO_INCREMENT,
    state_name VARCHAR(100) NOT NULL,
    state_type VARCHAR(30) NOT NULL DEFAULT 'State/UT',
    PRIMARY KEY (state_id),
    UNIQUE KEY uq_dim_state_name (state_name)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dim_financial_year (
    financial_year_id BIGINT NOT NULL AUTO_INCREMENT,
    financial_year_label VARCHAR(9) NOT NULL,
    start_year SMALLINT NOT NULL,
    end_year SMALLINT NOT NULL,
    PRIMARY KEY (financial_year_id),
    UNIQUE KEY uq_dim_financial_year_label (financial_year_label),
    CONSTRAINT chk_financial_year_range CHECK (end_year = start_year + 1)
) ENGINE=InnoDB;

-- STAGING TABLES: CSV imports go here first.
CREATE TABLE IF NOT EXISTS stg_major_port_traffic (
    port VARCHAR(150),
    financial_year VARCHAR(9),
    overseas_unloaded DECIMAL(20,3),
    overseas_loaded DECIMAL(20,3),
    overseas_total DECIMAL(20,3),
    coastal_unloaded DECIMAL(20,3),
    coastal_loaded DECIMAL(20,3),
    coastal_total DECIMAL(20,3),
    total_unloaded DECIMAL(20,3),
    total_loaded DECIMAL(20,3),
    total_traffic DECIMAL(20,3),
    financial_year_start SMALLINT,
    source_file VARCHAR(255),
    missing_numeric_cells INT,
    arithmetic_mismatch_checks INT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS stg_non_major_port_commodity_traffic (
    state VARCHAR(100),
    financial_year VARCHAR(9),
    petroleum_oil_lubricant_pol_other_products DECIMAL(20,3),
    iron_ore DECIMAL(20,3),
    building_material DECIMAL(20,3),
    coal DECIMAL(20,3),
    fertilizer_f_r_m DECIMAL(20,3),
    others DECIMAL(20,3),
    total_cargo_handled DECIMAL(20,3),
    financial_year_start SMALLINT,
    source_file VARCHAR(255),
    missing_numeric_cells INT,
    commodity_total_mismatch BOOLEAN
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS stg_non_major_port_movement_traffic (
    state_ut VARCHAR(100),
    financial_year VARCHAR(9),
    overseas_unloaded DECIMAL(20,3),
    overseas_loaded DECIMAL(20,3),
    overseas_total DECIMAL(20,3),
    coastal_unloaded DECIMAL(20,3),
    coastal_loaded DECIMAL(20,3),
    coastal_total DECIMAL(20,3),
    total_unloaded DECIMAL(20,3),
    total_loaded DECIMAL(20,3),
    total_traffic DECIMAL(20,3),
    financial_year_start SMALLINT,
    source_file VARCHAR(255),
    missing_numeric_cells INT
) ENGINE=InnoDB;

-- FACT TABLES
-- Grain: one row per major port per financial year.
CREATE TABLE IF NOT EXISTS fact_major_port_traffic (
    major_port_traffic_id BIGINT NOT NULL AUTO_INCREMENT,
    port_id BIGINT NOT NULL,
    financial_year_id BIGINT NOT NULL,
    overseas_unloaded DECIMAL(20,3),
    overseas_loaded DECIMAL(20,3),
    overseas_total DECIMAL(20,3),
    coastal_unloaded DECIMAL(20,3),
    coastal_loaded DECIMAL(20,3),
    coastal_total DECIMAL(20,3),
    total_unloaded DECIMAL(20,3),
    total_loaded DECIMAL(20,3),
    total_traffic DECIMAL(20,3),
    source_file VARCHAR(255) NOT NULL,
    missing_numeric_cells INT NOT NULL DEFAULT 0,
    arithmetic_mismatch_checks INT NOT NULL DEFAULT 0,
    PRIMARY KEY (major_port_traffic_id),
    UNIQUE KEY uq_major_port_year (port_id, financial_year_id),
    CONSTRAINT fk_major_port_dim FOREIGN KEY (port_id) REFERENCES dim_port(port_id),
    CONSTRAINT fk_major_year_dim FOREIGN KEY (financial_year_id) REFERENCES dim_financial_year(financial_year_id)
) ENGINE=InnoDB;

-- Grain: one row per non-major-port state per financial year.
CREATE TABLE IF NOT EXISTS fact_non_major_port_commodity_traffic (
    commodity_traffic_id BIGINT NOT NULL AUTO_INCREMENT,
    state_id BIGINT NOT NULL,
    financial_year_id BIGINT NOT NULL,
    petroleum_oil_lubricant_pol_other_products DECIMAL(20,3),
    iron_ore DECIMAL(20,3),
    building_material DECIMAL(20,3),
    coal DECIMAL(20,3),
    fertilizer_f_r_m DECIMAL(20,3),
    others DECIMAL(20,3),
    total_cargo_handled DECIMAL(20,3),
    source_file VARCHAR(255) NOT NULL,
    missing_numeric_cells INT NOT NULL DEFAULT 0,
    commodity_total_mismatch BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (commodity_traffic_id),
    UNIQUE KEY uq_non_major_state_year (state_id, financial_year_id),
    CONSTRAINT fk_commodity_state_dim FOREIGN KEY (state_id) REFERENCES dim_state(state_id),
    CONSTRAINT fk_commodity_year_dim FOREIGN KEY (financial_year_id) REFERENCES dim_financial_year(financial_year_id)
) ENGINE=InnoDB;

-- Grain: one row per Goa & Daman-Diu reporting unit per financial year.
CREATE TABLE IF NOT EXISTS fact_non_major_port_movement_traffic (
    movement_traffic_id BIGINT NOT NULL AUTO_INCREMENT,
    state_id BIGINT NOT NULL,
    financial_year_id BIGINT NOT NULL,
    overseas_unloaded DECIMAL(20,3),
    overseas_loaded DECIMAL(20,3),
    overseas_total DECIMAL(20,3),
    coastal_unloaded DECIMAL(20,3),
    coastal_loaded DECIMAL(20,3),
    coastal_total DECIMAL(20,3),
    total_unloaded DECIMAL(20,3),
    total_loaded DECIMAL(20,3),
    total_traffic DECIMAL(20,3),
    source_file VARCHAR(255) NOT NULL,
    missing_numeric_cells INT NOT NULL DEFAULT 0,
    PRIMARY KEY (movement_traffic_id),
    UNIQUE KEY uq_movement_state_year (state_id, financial_year_id),
    CONSTRAINT fk_movement_state_dim FOREIGN KEY (state_id) REFERENCES dim_state(state_id),
    CONSTRAINT fk_movement_year_dim FOREIGN KEY (financial_year_id) REFERENCES dim_financial_year(financial_year_id)
) ENGINE=InnoDB;

-- Confirm table creation
SHOW TABLES;

USE logi_intel_india;

SELECT COUNT(*) AS total_rows
FROM stg_major_port_traffic;

SELECT
    port,
    COUNT(*) AS imported_rows
FROM stg_major_port_traffic
GROUP BY port
ORDER BY port;

SELECT COUNT(*) AS blank_port_rows
FROM stg_major_port_traffic
WHERE port IS NULL OR TRIM(port) = '';

SELECT
    port,
    financial_year,
    COUNT(*) AS record_count
FROM stg_major_port_traffic
GROUP BY port, financial_year
HAVING COUNT(*) > 1;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT CONCAT(port, '|', financial_year)) AS unique_port_years
FROM stg_major_port_traffic;

SELECT
    port,
    MIN(financial_year) AS first_year,
    MAX(financial_year) AS last_year,
    COUNT(*) AS years_imported
FROM stg_major_port_traffic
GROUP BY port
ORDER BY port;

SELECT COUNT(*) AS total_rows
FROM stg_non_major_port_commodity_traffic;


SELECT
    state,
    COUNT(*) AS imported_rows
FROM stg_non_major_port_commodity_traffic
GROUP BY state
ORDER BY state;

SELECT COUNT(*) AS blank_state_rows
FROM stg_non_major_port_commodity_traffic
WHERE state IS NULL OR TRIM(state) = '';

USE logi_intel_india;

SELECT COUNT(*) AS total_rows
FROM stg_non_major_port_movement_traffic;

SELECT
    state_ut,
    COUNT(*) AS total_records,
    MIN(financial_year) AS first_year,
    MAX(financial_year) AS last_year
FROM stg_non_major_port_movement_traffic
GROUP BY state_ut;


USE logi_intel_india;

DESCRIBE dim_port;
DESCRIBE dim_state;
DESCRIBE dim_financial_year;

DESCRIBE fact_major_port_traffic;
DESCRIBE fact_non_major_port_commodity_traffic;
DESCRIBE fact_non_major_port_movement_traffic;
USE logi_intel_india;

INSERT IGNORE INTO dim_port
(port_name, port_type, state_or_region, is_combined_port)
VALUES
('Deendayal', 'Major', 'Gujarat', 0),
('Mumbai', 'Major', 'Maharashtra', 0),
('Jawaharlal Nehru Port', 'Major', 'Maharashtra', 0),
('Mormugao', 'Major', 'Goa', 0),
('New Mangalore', 'Major', 'Karnataka', 0),
('Cochin', 'Major', 'Kerala', 0),
('V.O. Chidambaranar', 'Major', 'Tamil Nadu', 0),
('Kamarajar', 'Major', 'Tamil Nadu', 0),
('Chennai', 'Major', 'Tamil Nadu', 0),
('Visakhapatnam', 'Major', 'Andhra Pradesh', 0),
('Kolkata & Haldia', 'Major', 'West Bengal', 1),
('Paradip', 'Major', 'Odisha', 0);

SELECT *
FROM dim_port
ORDER BY port_name;

USE logi_intel_india;

INSERT IGNORE INTO dim_state
(state_name, state_type)
VALUES
('Andhra Pradesh', 'State'),
('Gujarat', 'State'),
('Karnataka', 'State'),
('Kerala', 'State'),
('Maharashtra', 'State'),
('Odisha', 'State'),
('Puducherry', 'Union Territory'),
('Tamil Nadu', 'State'),
('Goa & Daman-Diu', 'State/UT');

SELECT *
FROM dim_state
ORDER BY state_name;

USE logi_intel_india;

INSERT IGNORE INTO dim_financial_year
(financial_year_label, start_year, end_year)

SELECT financial_year,
       CAST(LEFT(financial_year, 4) AS UNSIGNED),
       CAST(LEFT(financial_year, 4) AS UNSIGNED) + 1
FROM stg_major_port_traffic
WHERE financial_year REGEXP '^[0-9]{4}-[0-9]{2}$'

UNION

SELECT financial_year,
       CAST(LEFT(financial_year, 4) AS UNSIGNED),
       CAST(LEFT(financial_year, 4) AS UNSIGNED) + 1
FROM stg_non_major_port_commodity_traffic
WHERE financial_year REGEXP '^[0-9]{4}-[0-9]{2}$'

UNION

SELECT financial_year,
       CAST(LEFT(financial_year, 4) AS UNSIGNED),
       CAST(LEFT(financial_year, 4) AS UNSIGNED) + 1
FROM stg_non_major_port_movement_traffic
WHERE financial_year REGEXP '^[0-9]{4}-[0-9]{2}$';

SELECT
    COUNT(*) AS total_financial_years,
    MIN(start_year) AS first_year,
    MAX(end_year) AS last_year
FROM dim_financial_year;

SELECT *
FROM dim_financial_year
ORDER BY start_year;

USE logi_intel_india;

INSERT INTO fact_major_port_traffic
(
    port_id,
    financial_year_id,
    overseas_unloaded,
    overseas_loaded,
    overseas_total,
    coastal_unloaded,
    coastal_loaded,
    coastal_total,
    total_unloaded,
    total_loaded,
    total_traffic,
    source_file,
    missing_numeric_cells,
    arithmetic_mismatch_checks
)
SELECT
    p.port_id,
    fy.financial_year_id,
    s.overseas_unloaded,
    s.overseas_loaded,
    s.overseas_total,
    s.coastal_unloaded,
    s.coastal_loaded,
    s.coastal_total,
    s.total_unloaded,
    s.total_loaded,
    s.total_traffic,
    s.source_file,
    s.missing_numeric_cells,
    s.arithmetic_mismatch_checks
FROM stg_major_port_traffic s
JOIN dim_port p
    ON s.port = p.port_name
JOIN dim_financial_year fy
    ON s.financial_year = fy.financial_year_label
WHERE NOT EXISTS (
    SELECT 1
    FROM fact_major_port_traffic f
    WHERE f.port_id = p.port_id
      AND f.financial_year_id = fy.financial_year_id
);

SELECT COUNT(*) AS total_fact_records
FROM fact_major_port_traffic;

SELECT COUNT(*) AS unmatched_records
FROM stg_major_port_traffic s
LEFT JOIN dim_port p
    ON s.port = p.port_name
LEFT JOIN dim_financial_year fy
    ON s.financial_year = fy.financial_year_label
WHERE p.port_id IS NULL
   OR fy.financial_year_id IS NULL;
   
   
   
   INSERT INTO fact_non_major_port_commodity_traffic
(
    state_id,
    financial_year_id,
    petroleum_oil_lubricant_pol_other_products,
    iron_ore,
    building_material,
    coal,
    fertilizer_f_r_m,
    others,
    total_cargo_handled,
    source_file,
    missing_numeric_cells,
    commodity_total_mismatch
)
SELECT
    d.state_id,
    fy.financial_year_id,
    s.petroleum_oil_lubricant_pol_other_products,
    s.iron_ore,
    s.building_material,
    s.coal,
    s.fertilizer_f_r_m,
    s.others,
    s.total_cargo_handled,
    s.source_file,
    s.missing_numeric_cells,
    s.commodity_total_mismatch
FROM stg_non_major_port_commodity_traffic s
JOIN dim_state d
    ON s.state = d.state_name
JOIN dim_financial_year fy
    ON s.financial_year = fy.financial_year_label
WHERE NOT EXISTS (
    SELECT 1
    FROM fact_non_major_port_commodity_traffic f
    WHERE f.state_id = d.state_id
      AND f.financial_year_id = fy.financial_year_id
);

SELECT COUNT(*) AS total_fact_records
FROM fact_non_major_port_commodity_traffic;

SELECT COUNT(*) AS unmatched_records
FROM stg_non_major_port_commodity_traffic s
LEFT JOIN dim_state d
    ON s.state = d.state_name
LEFT JOIN dim_financial_year fy
    ON s.financial_year = fy.financial_year_label
WHERE d.state_id IS NULL
   OR fy.financial_year_id IS NULL;
   
   SELECT
    s.state,
    s.financial_year,
    d.state_id,
    fy.financial_year_id
FROM stg_non_major_port_commodity_traffic s
LEFT JOIN dim_state d
    ON TRIM(s.state) = d.state_name
LEFT JOIN dim_financial_year fy
    ON TRIM(s.financial_year) = fy.financial_year_label
WHERE d.state_id IS NULL
   OR fy.financial_year_id IS NULL;
   
   SELECT
    financial_year,
    LENGTH(financial_year) AS char_length,
    HEX(financial_year) AS hex_value
FROM stg_non_major_port_commodity_traffic
WHERE state = 'Gujarat'
  AND financial_year LIKE '2008-09%';
  
 
 UPDATE stg_non_major_port_commodity_traffic
SET financial_year = TRIM(TRAILING '$' FROM financial_year)
WHERE state = 'Gujarat'
  AND financial_year = '2008-09$';
  
  SELECT state, financial_year, LENGTH(financial_year)
FROM stg_non_major_port_commodity_traffic
WHERE state = 'Gujarat'
  AND financial_year LIKE '2008%';
  
  SELECT COUNT(*) AS unmatched_records
FROM stg_non_major_port_commodity_traffic s
LEFT JOIN dim_state d
    ON TRIM(s.state) = d.state_name
LEFT JOIN dim_financial_year fy
    ON TRIM(s.financial_year) = fy.financial_year_label
WHERE d.state_id IS NULL
   OR fy.financial_year_id IS NULL;
   
   

INSERT INTO fact_non_major_port_commodity_traffic (
    state_id,
    financial_year_id,
    petroleum_oil_lubricant_pol_other_products,
    iron_ore,
    building_material,
    coal,
    fertilizer_f_r_m,
    others,
    total_cargo_handled,
    source_file,
    missing_numeric_cells,
    commodity_total_mismatch
)
SELECT
    d.state_id,
    fy.financial_year_id,
    s.petroleum_oil_lubricant_pol_other_products,
    s.iron_ore,
    s.building_material,
    s.coal,
    s.fertilizer_f_r_m,
    s.others,
    s.total_cargo_handled,
    s.source_file,
    s.missing_numeric_cells,
    s.commodity_total_mismatch
FROM stg_non_major_port_commodity_traffic s
JOIN dim_state d
    ON TRIM(s.state) = d.state_name
JOIN dim_financial_year fy
    ON TRIM(s.financial_year) = fy.financial_year_label
WHERE NOT EXISTS (
    SELECT 1
    FROM fact_non_major_port_commodity_traffic f
    WHERE f.state_id = d.state_id
      AND f.financial_year_id = fy.financial_year_id
);

SELECT COUNT(*) AS total_fact_records
FROM fact_non_major_port_commodity_traffic;

SELECT
    state_id,
    financial_year_id,
    COUNT(*) AS record_count
FROM fact_non_major_port_commodity_traffic
GROUP BY state_id, financial_year_id
HAVING COUNT(*) > 1;

SELECT COUNT(*) AS total_fact_records
FROM fact_non_major_port_commodity_traffic;

SELECT COUNT(*) AS total_rows
FROM stg_non_major_port_movement_traffic;

SELECT COUNT(*) AS unmatched_records
FROM stg_non_major_port_movement_traffic s
LEFT JOIN dim_state d
    ON TRIM(s.state) = d.state_name
LEFT JOIN dim_financial_year fy
    ON TRIM(s.financial_year) = fy.financial_year_label
WHERE d.state_id IS NULL
   OR fy.financial_year_id IS NULL;
   
   DESCRIBE stg_non_major_port_movement_traffic;
   
   SELECT
    s.state_ut,
    s.financial_year,
    d.state_id,
    fy.financial_year_id
FROM stg_non_major_port_movement_traffic s
LEFT JOIN dim_state d
    ON TRIM(s.state_ut) = d.state_name
LEFT JOIN dim_financial_year fy
    ON TRIM(s.financial_year) = fy.financial_year_label
WHERE d.state_id IS NULL
   OR fy.financial_year_id IS NULL;
   
SELECT state_id, financial_year_id, COUNT(*) AS record_count
FROM fact_non_major_port_movement_traffic
GROUP BY state_id, financial_year_id
HAVING COUNT(*) > 1;

SELECT 'Major Ports' AS dataset,
       COUNT(*) AS total_records
FROM fact_major_port_traffic

UNION ALL

SELECT 'Non-Major Port Commodity',
       COUNT(*)
FROM fact_non_major_port_commodity_traffic

UNION ALL

SELECT 'Non-Major Port Movement',
       COUNT(*)
FROM fact_non_major_port_movement_traffic;

SELECT
    p.port_name,
    fy.financial_year_label,
    f.total_traffic
FROM fact_major_port_traffic f
JOIN dim_port p
    ON f.port_id = p.port_id
JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id
WHERE f.total_traffic IS NOT NULL
ORDER BY f.total_traffic DESC
LIMIT 10;


SELECT
    p.port_name,
    fy.financial_year_label,
    f.total_traffic
FROM fact_major_port_traffic f
JOIN dim_port p
    ON f.port_id = p.port_id
JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id
WHERE fy.financial_year_label = '2024-25'
ORDER BY f.total_traffic DESC;

SELECT
    p.port_name,
    f.total_traffic,
    ROUND(
        f.total_traffic * 100.0 /
        SUM(f.total_traffic) OVER (),
        2
    ) AS traffic_share_pct
FROM fact_major_port_traffic f
JOIN dim_port p
    ON f.port_id = p.port_id
JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id
WHERE fy.financial_year_label = '2024-25'
ORDER BY f.total_traffic DESC;

WITH port_traffic AS (
    SELECT
        p.port_name,
        fy.financial_year_label,
        fy.start_year,
        f.total_traffic
    FROM fact_major_port_traffic f
    JOIN dim_port p
        ON f.port_id = p.port_id
    JOIN dim_financial_year fy
        ON f.financial_year_id = fy.financial_year_id
),
growth AS (
    SELECT
        port_name,
        financial_year_label,
        start_year,
        total_traffic,
        LAG(total_traffic) OVER (
            PARTITION BY port_name
            ORDER BY start_year
        ) AS previous_year_traffic
    FROM port_traffic
)
SELECT
    port_name,
    financial_year_label,
    total_traffic,
    previous_year_traffic,
    ROUND(
        (total_traffic - previous_year_traffic)
        * 100.0 / NULLIF(previous_year_traffic, 0),
        2
    ) AS yoy_growth_pct
FROM growth
WHERE previous_year_traffic IS NOT NULL
ORDER BY port_name, start_year;

WITH port_traffic AS (
    SELECT
        p.port_name,
        fy.financial_year_label,
        fy.start_year,
        f.total_traffic,
        LAG(f.total_traffic) OVER (
            PARTITION BY p.port_id
            ORDER BY fy.start_year
        ) AS previous_year_traffic
    FROM fact_major_port_traffic f
    JOIN dim_port p
        ON f.port_id = p.port_id
    JOIN dim_financial_year fy
        ON f.financial_year_id = fy.financial_year_id
)
SELECT
    port_name,
    financial_year_label,
    total_traffic,
    previous_year_traffic,
    ROUND(
        (total_traffic - previous_year_traffic)
        / NULLIF(previous_year_traffic, 0) * 100,
        2
    ) AS yoy_growth_pct
FROM port_traffic
WHERE previous_year_traffic IS NOT NULL
ORDER BY port_name, start_year;

WITH port_traffic AS (
    SELECT
        p.port_name,
        fy.financial_year_label,
        fy.start_year,
        f.total_traffic,

        LAG(f.total_traffic) OVER (
            PARTITION BY p.port_id
            ORDER BY fy.start_year
        ) AS previous_year_traffic,

        LAG(fy.start_year) OVER (
            PARTITION BY p.port_id
            ORDER BY fy.start_year
        ) AS previous_start_year

    FROM fact_major_port_traffic f
    JOIN dim_port p
        ON f.port_id = p.port_id
    JOIN dim_financial_year fy
        ON f.financial_year_id = fy.financial_year_id
)

SELECT
    port_name,
    financial_year_label,
    total_traffic,
    previous_year_traffic,

    ROUND(
        (total_traffic - previous_year_traffic)
        / NULLIF(previous_year_traffic, 0) * 100,
        2
    ) AS yoy_growth_pct

FROM port_traffic
WHERE start_year - previous_start_year = 1
ORDER BY port_name, start_year;



SELECT
    p.port_name,
    fy.financial_year_label,
    f.overseas_total,
    f.coastal_total,
    f.total_traffic,

    ROUND(
        f.overseas_total * 100.0 /
        NULLIF(f.total_traffic, 0), 2
    ) AS overseas_share_pct,

    ROUND(
        f.coastal_total * 100.0 /
        NULLIF(f.total_traffic, 0), 2
    ) AS coastal_share_pct

FROM fact_major_port_traffic f

JOIN dim_port p
    ON f.port_id = p.port_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

WHERE fy.financial_year_label = '2024-25'
  AND f.total_traffic IS NOT NULL

ORDER BY f.total_traffic DESC;

SELECT
    fy.financial_year_label,
    COUNT(DISTINCT f.state_id) AS states_reporting
FROM fact_non_major_port_commodity_traffic f
JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id
GROUP BY
    fy.financial_year_label,
    fy.start_year
ORDER BY fy.start_year DESC;


SELECT
    s.state_name,
    fy.financial_year_label,
    f.total_cargo_handled,

    ROUND(
        f.total_cargo_handled * 100.0 /
        SUM(f.total_cargo_handled) OVER (),
        2
    ) AS cargo_share_pct

FROM fact_non_major_port_commodity_traffic f

JOIN dim_state s
    ON f.state_id = s.state_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

WHERE fy.financial_year_label = '2019-20'
  AND f.total_cargo_handled IS NOT NULL

ORDER BY f.total_cargo_handled DESC;

SELECT
    s.state_name,
    fy.financial_year_label,

    f.petroleum_oil_lubricant_pol_other_products,
    f.iron_ore,
    f.building_material,
    f.coal,
    f.fertilizer_f_r_m,
    f.others,
    f.total_cargo_handled

FROM fact_non_major_port_commodity_traffic f

JOIN dim_state s
    ON f.state_id = s.state_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

WHERE fy.financial_year_label = '2019-20'

ORDER BY f.total_cargo_handled DESC;


SELECT
    s.state_name,
    fy.financial_year_label,

    ROUND(f.petroleum_oil_lubricant_pol_other_products
        * 100.0 / NULLIF(f.total_cargo_handled, 0), 2)
        AS pol_share_pct,

    ROUND(f.iron_ore
        * 100.0 / NULLIF(f.total_cargo_handled, 0), 2)
        AS iron_ore_share_pct,

    ROUND(f.building_material
        * 100.0 / NULLIF(f.total_cargo_handled, 0), 2)
        AS building_material_share_pct,

    ROUND(f.coal
        * 100.0 / NULLIF(f.total_cargo_handled, 0), 2)
        AS coal_share_pct,

    ROUND(f.fertilizer_f_r_m
        * 100.0 / NULLIF(f.total_cargo_handled, 0), 2)
        AS fertilizer_share_pct,

    ROUND(f.others
        * 100.0 / NULLIF(f.total_cargo_handled, 0), 2)
        AS others_share_pct

FROM fact_non_major_port_commodity_traffic f

JOIN dim_state s
    ON f.state_id = s.state_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

WHERE fy.financial_year_label = '2019-20'

ORDER BY f.total_cargo_handled DESC;


SELECT
    fy.financial_year_label,
    fy.start_year,
    COUNT(DISTINCT f.state_id) AS states_reporting,
    SUM(f.total_cargo_handled) AS combined_cargo,

    LAG(SUM(f.total_cargo_handled)) OVER (
        ORDER BY fy.start_year
    ) AS previous_year_cargo

FROM fact_non_major_port_commodity_traffic f

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

WHERE fy.start_year >= 2010

GROUP BY
    fy.financial_year_id,
    fy.financial_year_label,
    fy.start_year

ORDER BY fy.start_year;


SELECT
    s.state_name,
    CASE
        WHEN f.state_id IS NULL THEN 'Missing'
        ELSE 'Available'
    END AS reporting_status
FROM dim_state s
LEFT JOIN fact_non_major_port_commodity_traffic f
    ON s.state_id = f.state_id
LEFT JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id
    AND fy.financial_year_label = '2024-25'
WHERE s.state_id IN (
    SELECT DISTINCT state_id
    FROM fact_non_major_port_commodity_traffic
)
GROUP BY s.state_id, s.state_name, f.state_id
ORDER BY s.state_name;

SELECT
    s.state_name,
    CASE
        WHEN f.state_id IS NULL THEN 'Missing'
        ELSE 'Available'
    END AS reporting_status
FROM dim_state s
LEFT JOIN fact_non_major_port_commodity_traffic f
    ON s.state_id = f.state_id
   AND f.financial_year_id = (
       SELECT financial_year_id
       FROM dim_financial_year
       WHERE financial_year_label = '2024-25'
   )
WHERE s.state_id IN (
    SELECT DISTINCT state_id
    FROM fact_non_major_port_commodity_traffic
)
ORDER BY s.state_name;



SELECT
    fy.financial_year_label,
    fy.start_year,
    COUNT(DISTINCT f.state_id) AS states_reporting,
    SUM(f.total_cargo_handled) AS seven_state_cargo

FROM fact_non_major_port_commodity_traffic f

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

JOIN dim_state s
    ON f.state_id = s.state_id

WHERE fy.start_year >= 2010
  AND s.state_name IN (
      'Andhra Pradesh',
      'Gujarat',
      'Karnataka',
      'Kerala',
      'Maharashtra',
      'Odisha',
      'Tamil Nadu'
  )

GROUP BY
    fy.financial_year_label,
    fy.start_year

ORDER BY fy.start_year;


WITH yearly_cargo AS (
    SELECT
        fy.financial_year_label,
        fy.start_year,
        SUM(f.total_cargo_handled) AS total_cargo
    FROM fact_non_major_port_commodity_traffic f
    JOIN dim_financial_year fy
        ON f.financial_year_id = fy.financial_year_id
    JOIN dim_state s
        ON f.state_id = s.state_id
    WHERE fy.start_year >= 2010
      AND s.state_name IN (
          'Andhra Pradesh',
          'Gujarat',
          'Karnataka',
          'Kerala',
          'Maharashtra',
          'Odisha',
          'Tamil Nadu'
      )
    GROUP BY fy.financial_year_label, fy.start_year
),
growth AS (
    SELECT
        financial_year_label,
        start_year,
        total_cargo,
        LAG(total_cargo) OVER (
            ORDER BY start_year
        ) AS previous_year_cargo
    FROM yearly_cargo
)
SELECT
    financial_year_label,
    total_cargo,
    previous_year_cargo,
    ROUND(
        (total_cargo - previous_year_cargo)
        * 100.0 / NULLIF(previous_year_cargo, 0),
        2
    ) AS yoy_growth_pct
FROM growth
ORDER BY start_year;


SELECT
    s.state_name,

    SUM(
        CASE
            WHEN fy.financial_year_label = '2023-24'
            THEN f.total_cargo_handled
        END
    ) AS cargo_2023_24,

    SUM(
        CASE
            WHEN fy.financial_year_label = '2024-25'
            THEN f.total_cargo_handled
        END
    ) AS cargo_2024_25,

    ROUND(
        (
            SUM(CASE
                WHEN fy.financial_year_label = '2024-25'
                THEN f.total_cargo_handled
            END)
            -
            SUM(CASE
                WHEN fy.financial_year_label = '2023-24'
                THEN f.total_cargo_handled
            END)
        ) * 100.0
        /
        NULLIF(
            SUM(CASE
                WHEN fy.financial_year_label = '2023-24'
                THEN f.total_cargo_handled
            END),
            0
        ),
        2
    ) AS yoy_growth_pct

FROM fact_non_major_port_commodity_traffic f

JOIN dim_state s
    ON f.state_id = s.state_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

WHERE fy.financial_year_label IN ('2023-24', '2024-25')
  AND s.state_name IN (
      'Andhra Pradesh',
      'Gujarat',
      'Karnataka',
      'Kerala',
      'Maharashtra',
      'Odisha',
      'Tamil Nadu'
  )

GROUP BY s.state_name

ORDER BY yoy_growth_pct DESC;


SELECT
    s.state_name,

    SUM(CASE
        WHEN fy.financial_year_label = '2023-24'
        THEN f.total_cargo_handled
    END) AS cargo_2023_24,

    SUM(CASE
        WHEN fy.financial_year_label = '2024-25'
        THEN f.total_cargo_handled
    END) AS cargo_2024_25,

    SUM(CASE
        WHEN fy.financial_year_label = '2024-25'
        THEN f.total_cargo_handled
    END)
    -
    SUM(CASE
        WHEN fy.financial_year_label = '2023-24'
        THEN f.total_cargo_handled
    END) AS absolute_change

FROM fact_non_major_port_commodity_traffic f

JOIN dim_state s
    ON f.state_id = s.state_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

WHERE fy.financial_year_label IN ('2023-24', '2024-25')

GROUP BY s.state_name

ORDER BY absolute_change DESC;

CREATE OR REPLACE VIEW vw_major_port_traffic_analysis AS
SELECT
    p.port_name,
    fy.financial_year_label,
    fy.start_year,
    f.total_traffic,
    f.overseas_total,
    f.coastal_total,

    ROUND(
        f.overseas_total * 100.0 /
        NULLIF(f.total_traffic, 0), 2
    ) AS overseas_share_pct,

    ROUND(
        f.coastal_total * 100.0 /
        NULLIF(f.total_traffic, 0), 2
    ) AS coastal_share_pct

FROM fact_major_port_traffic f

JOIN dim_port p
    ON f.port_id = p.port_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id;
    
    
    SELECT *
FROM vw_major_port_traffic_analysis
WHERE financial_year_label = '2024-25'
ORDER BY total_traffic DESC;


CREATE OR REPLACE VIEW vw_non_major_state_commodity_analysis AS
SELECT
    s.state_name,
    fy.financial_year_label,
    fy.start_year,

    f.petroleum_oil_lubricant_pol_other_products,
    f.iron_ore,
    f.building_material,
    f.coal,
    f.fertilizer_f_r_m,
    f.others,
    f.total_cargo_handled,

    ROUND(
        f.petroleum_oil_lubricant_pol_other_products
        * 100.0 / NULLIF(f.total_cargo_handled, 0),
        2
    ) AS pol_share_pct,

    ROUND(
        f.iron_ore * 100.0 / NULLIF(f.total_cargo_handled, 0),
        2
    ) AS iron_ore_share_pct,

    ROUND(
        f.coal * 100.0 / NULLIF(f.total_cargo_handled, 0),
        2
    ) AS coal_share_pct,

    ROUND(
        f.others * 100.0 / NULLIF(f.total_cargo_handled, 0),
        2
    ) AS others_share_pct

FROM fact_non_major_port_commodity_traffic f

JOIN dim_state s
    ON f.state_id = s.state_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id;
    
    
    SELECT *
FROM vw_non_major_state_commodity_analysis
WHERE financial_year_label = '2019-20'
ORDER BY total_cargo_handled DESC;


CREATE OR REPLACE VIEW vw_non_major_7state_yoy_growth AS

WITH yearly_cargo AS (
    SELECT
        fy.financial_year_label,
        fy.start_year,
        COUNT(DISTINCT f.state_id) AS states_reporting,
        SUM(f.total_cargo_handled) AS total_cargo

    FROM fact_non_major_port_commodity_traffic f

    JOIN dim_financial_year fy
        ON f.financial_year_id = fy.financial_year_id

    JOIN dim_state s
        ON f.state_id = s.state_id

    WHERE s.state_name IN (
        'Andhra Pradesh',
        'Gujarat',
        'Karnataka',
        'Kerala',
        'Maharashtra',
        'Odisha',
        'Tamil Nadu'
    )

    GROUP BY
        fy.financial_year_label,
        fy.start_year
),

growth_calculation AS (
    SELECT
        financial_year_label,
        start_year,
        states_reporting,
        total_cargo,

        LAG(total_cargo) OVER (
            ORDER BY start_year
        ) AS previous_year_cargo

    FROM yearly_cargo
)

SELECT
    financial_year_label,
    start_year,
    states_reporting,
    total_cargo,
    previous_year_cargo,

    ROUND(
        (total_cargo - previous_year_cargo)
        * 100.0 / NULLIF(previous_year_cargo, 0),
        2
    ) AS yoy_growth_pct

FROM growth_calculation;


SELECT *
FROM vw_non_major_7state_yoy_growth
WHERE start_year >= 2010
ORDER BY start_year;

SELECT
    financial_year_label,
    states_reporting,
    total_cargo
FROM vw_non_major_7state_yoy_growth
WHERE financial_year_label IN ('2009-10', '2010-11');


 SELECT *
FROM vw_logi_intel_data_quality;

SELECT
    port_name,
    financial_year_label,
    total_traffic,
    missing_numeric_cells,
    arithmetic_mismatch_checks
FROM fact_major_port_traffic f
JOIN dim_port p
    ON f.port_id = p.port_id
JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id
WHERE f.missing_numeric_cells > 0
   OR f.arithmetic_mismatch_checks > 0
ORDER BY p.port_name, fy.start_year;


SELECT
    p.port_name,
    fy.financial_year_label,

    f.overseas_unloaded,
    f.overseas_loaded,
    f.overseas_total,

    f.coastal_unloaded,
    f.coastal_loaded,
    f.coastal_total,

    f.total_unloaded,
    f.total_loaded,
    f.total_traffic,

    ROUND(
        f.overseas_unloaded + f.overseas_loaded
        - f.overseas_total, 3
    ) AS overseas_difference,

    ROUND(
        f.coastal_unloaded + f.coastal_loaded
        - f.coastal_total, 3
    ) AS coastal_difference,

    ROUND(
        f.total_unloaded + f.total_loaded
        - f.total_traffic, 3
    ) AS overall_difference

FROM fact_major_port_traffic f

JOIN dim_port p
    ON f.port_id = p.port_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id

WHERE f.arithmetic_mismatch_checks > 0

ORDER BY p.port_name, fy.start_year;


SELECT
    s.state_name,
    fy.financial_year_label,
    f.petroleum_oil_lubricant_pol_other_products,
    f.iron_ore,
    f.building_material,
    f.coal,
    f.fertilizer_f_r_m,
    f.others,
    f.total_cargo_handled,
    f.commodity_total_mismatch,
    (
        COALESCE(f.petroleum_oil_lubricant_pol_other_products, 0)
        + COALESCE(f.iron_ore, 0)
        + COALESCE(f.building_material, 0)
        + COALESCE(f.coal, 0)
        + COALESCE(f.fertilizer_f_r_m, 0)
        + COALESCE(f.others, 0)
    ) AS calculated_total
FROM fact_non_major_port_commodity_traffic f
JOIN dim_state s
    ON f.state_id = s.state_id
JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id
WHERE f.commodity_total_mismatch = 1
ORDER BY s.state_name, fy.start_year;



CREATE OR REPLACE VIEW vw_non_major_commodity_quality AS

SELECT
    s.state_name,
    fy.financial_year_label,
    f.total_cargo_handled,

    (
        COALESCE(f.petroleum_oil_lubricant_pol_other_products, 0)
        + COALESCE(f.iron_ore, 0)
        + COALESCE(f.building_material, 0)
        + COALESCE(f.coal, 0)
        + COALESCE(f.fertilizer_f_r_m, 0)
        + COALESCE(f.others, 0)
    ) AS calculated_total,

    ROUND(
        f.total_cargo_handled -
        (
            COALESCE(f.petroleum_oil_lubricant_pol_other_products, 0)
            + COALESCE(f.iron_ore, 0)
            + COALESCE(f.building_material, 0)
            + COALESCE(f.coal, 0)
            + COALESCE(f.fertilizer_f_r_m, 0)
            + COALESCE(f.others, 0)
        ), 3
    ) AS difference,

    CASE
        WHEN f.total_cargo_handled > 0
         AND COALESCE(f.petroleum_oil_lubricant_pol_other_products, 0) = 0
         AND COALESCE(f.iron_ore, 0) = 0
         AND COALESCE(f.building_material, 0) = 0
         AND COALESCE(f.coal, 0) = 0
         AND COALESCE(f.fertilizer_f_r_m, 0) = 0
         AND COALESCE(f.others, 0) = 0
        THEN 'Breakdown unavailable or zero-coded'

        WHEN ABS(
            f.total_cargo_handled -
            (
                COALESCE(f.petroleum_oil_lubricant_pol_other_products, 0)
                + COALESCE(f.iron_ore, 0)
                + COALESCE(f.building_material, 0)
                + COALESCE(f.coal, 0)
                + COALESCE(f.fertilizer_f_r_m, 0)
                + COALESCE(f.others, 0)
            )
        ) <= 1
        THEN 'Small arithmetic difference'

        ELSE 'Significant arithmetic difference'
    END AS quality_classification

FROM fact_non_major_port_commodity_traffic f
JOIN dim_state s
    ON f.state_id = s.state_id
JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id;
    
    
    SELECT
    quality_classification,
    COUNT(*) AS record_count
FROM vw_non_major_commodity_quality
WHERE quality_classification <> 'Small arithmetic difference'
GROUP BY quality_classification;


SELECT
    s.state_name,
    fy.financial_year_label,
    f.total_traffic,
    f.missing_numeric_cells
FROM fact_non_major_port_movement_traffic f
JOIN dim_state s
    ON f.state_id = s.state_id
JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id
WHERE f.missing_numeric_cells > 0
ORDER BY fy.start_year;

SHOW FULL TABLES
WHERE Table_type = 'VIEW';


CREATE OR REPLACE VIEW vw_non_major_movement_analysis AS
SELECT
    s.state_name,
    fy.financial_year_label,
    fy.start_year,

    f.overseas_unloaded,
    f.overseas_loaded,
    f.overseas_total,

    f.coastal_unloaded,
    f.coastal_loaded,
    f.coastal_total,

    f.total_unloaded,
    f.total_loaded,
    f.total_traffic,

    ROUND(
        f.overseas_total * 100.0 /
        NULLIF(f.total_traffic, 0), 2
    ) AS overseas_share_pct,

    ROUND(
        f.coastal_total * 100.0 /
        NULLIF(f.total_traffic, 0), 2
    ) AS coastal_share_pct,

    f.missing_numeric_cells

FROM fact_non_major_port_movement_traffic f

JOIN dim_state s
    ON f.state_id = s.state_id

JOIN dim_financial_year fy
    ON f.financial_year_id = fy.financial_year_id;
    
    
    SELECT *
FROM vw_non_major_movement_analysis
ORDER BY start_year;


SELECT *
FROM vw_major_port_traffic_analysis
ORDER BY start_year, port_name;


SELECT *
FROM vw_non_major_state_commodity_analysis
ORDER BY start_year, state_name;

SELECT *
FROM vw_non_major_7state_yoy_growth
ORDER BY start_year, state_name;

SELECT *
FROM vw_non_major_7state_yoy_growth
ORDER BY start_year;

SELECT *
FROM vw_logi_intel_data_quality;

SELECT *
FROM vw_non_major_commodity_quality
ORDER BY financial_year_label, state_name;

SELECT *
FROM vw_non_major_movement_analysis
ORDER BY start_year;-- 

USE logi_intel_india;

SELECT
    financial_year_label,
    start_year,
    states_reporting,
    total_cargo,
    yoy_growth_pct
FROM vw_non_major_7state_yoy_growth
ORDER BY start_year;

SELECT
    financial_year_label,
    start_year,
    states_reporting,
    total_cargo,
    CASE
        WHEN start_year = 1987 THEN NULL
        ELSE yoy_growth_pct
    END AS comparable_yoy_growth_pct
FROM vw_non_major_7state_yoy_growth
WHERE start_year >= 1987
ORDER BY start_year;


CREATE OR REPLACE VIEW vw_non_major_7state_historical_trends AS
SELECT
    financial_year_label,
    start_year,
    states_reporting,
    total_cargo,
    CASE
        WHEN start_year = 1987 THEN NULL
        ELSE yoy_growth_pct
    END AS comparable_yoy_growth_pct
FROM vw_non_major_7state_yoy_growth
WHERE start_year >= 1987
  AND states_reporting = 7;
  
  
  SELECT *
FROM vw_non_major_7state_historical_trends
ORDER BY start_year;