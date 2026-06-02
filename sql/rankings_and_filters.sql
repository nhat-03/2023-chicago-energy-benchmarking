-- ============================================================
-- rankings_and_filters.sql
-- Chicago Energy Benchmarking 2023 — Rankings and Filters
-- Phase 1 — SQL Session 3
-- ============================================================

-- PROJECT NOTES:
-- Possible Phase 2 project: Office vs. Multifamily Housing energy use
-- over time, investigated through the lens of remote work shifts
-- and return-to-office trends (2019–2023 multi-year data).
-- Would require loading multiple annual Chicago benchmarking CSVs
-- and adding a time-series analysis layer.

-- ============================================================

-- Query 1: Rank buildings by Site EUI within each property type
-- Rank 1 = most energy efficient (lowest EUI)
-- Source: Chicago Energy Benchmarking 2023

SELECT
    chicago_building_id,
    property_type,
    site_eui,
    RANK() OVER (PARTITION BY property_type ORDER BY site_eui ASC) AS eui_rank,
    COUNT(*) OVER (PARTITION BY property_type) AS total_in_type
FROM buildings
ORDER BY property_type, eui_rank;
-----------------------------------------------------

-- Query 1b: Rank buildings by Site EUI within each property type
-- Includes percentile so rank is meaningful across different-sized groups
-- Rank 1 = most energy efficient (lowest EUI)
-- Source: Chicago Energy Benchmarking 2023

SELECT
	chicago_building_id,
	property_type,
	site_eui,
	RANK() OVER (PARTITION BY property_type ORDER BY site_eui ASC) AS eui_rank,
	COUNT(*) OVER (PARTITION BY property_type) AS total_in_type,
	ROUND(
		CAST(RANK() OVER (PARTITION BY property_type ORDER BY site_eui ASC) AS REAL)
        / COUNT(*) OVER (PARTITION BY property_type) * 100
    , 1) AS percentile
FROM buildings
-- WHERE property_type = "K-12 School"
ORDER BY property_type, eui_rank;

-----------------------------------------------------

-- Query 2: Flag underperforming buildings
-- Underperforming = Site EUI more than 50% above the median for their property type
-- Source: Chicago Energy Benchmarking 2023

WITH type_medians AS (
    SELECT
        property_type,
        ROUND(AVG(site_eui), 1) AS median_eui
    FROM (
        SELECT
            property_type,
            site_eui,
            ROW_NUMBER() OVER (PARTITION BY property_type ORDER BY site_eui) AS row_num,
            COUNT(*) OVER (PARTITION BY property_type) AS total_rows
        FROM buildings
    )
    WHERE
        (total_rows % 2 = 1 AND row_num = (total_rows + 1) / 2)
        OR
        (total_rows % 2 = 0 AND row_num IN (total_rows / 2, total_rows / 2 + 1))
    GROUP BY property_type
)
SELECT
    b.chicago_building_id,
    b.property_type,
    b.site_eui,
    t.median_eui,
    ROUND((b.site_eui - t.median_eui) / t.median_eui * 100, 1) AS pct_above_median
FROM buildings b
JOIN type_medians t ON b.property_type = t.property_type
WHERE b.site_eui > t.median_eui * 1.5
ORDER BY pct_above_median DESC;
-----------------------------------------------------

-- Query 3: Head-to-head distribution comparison — Office vs. K-12 School
-- Breaks each property type into EUI performance tiers
-- Source: Chicago Energy Benchmarking 2023

SELECT
	property_type,
	COUNT(*) AS building_count,
	ROUND(AVG(site_eui), 1) AS avg_eui,
	MIN(site_eui) AS min_eui,
	MAX(site_eui) AS max_eui,
	CASE
		WHEN site_eui < 40 THEN '1. Under 40'
		WHEN site_eui < 80 THEN '2. 40–79'
		WHEN site_eui < 120 THEN '3. 80–119'
		WHEN site_eui < 200 THEN '4. 120–199'
    ELSE '5. 200+'
END AS eui_tier
FROM buildings
WHERE property_type IN ('Office', 'K-12 School')
GROUP BY property_type, eui_tier
ORDER BY property_type, eui_tier;

-- Tab 2: Individual buildings with percentile rank
-- For scatter plot: EUI vs. ENERGY STAR score, colored by property type

SELECT
    chicago_building_id,
    property_type,
    site_eui,
    energy_star_score,
    ROUND(
        CAST(RANK() OVER (PARTITION BY property_type ORDER BY site_eui ASC) AS REAL)
        / COUNT(*) OVER (PARTITION BY property_type) * 100
    , 1) AS eui_percentile
FROM buildings
ORDER BY property_type, site_eui;
	