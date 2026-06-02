-- Summary: Median Site EUI and ENERGY STAR Score by Property Type
-- Source: Chicago Energy Benchmarking 2023
-- 2,249 buildings across 16 consistent property types

/* medians medians EDI & Energy STAR */
/* CTE — Common Table Expression */
WITH eui_median AS (
	SELECT
		property_type,
		MAX(total_rows) as building_count,
		ROUND(AVG(site_eui), 1) as median_eui
	FROM (
		SELECT
			property_type,
			site_eui,
			ROW_NUMBER() OVER (PARTITION BY property_type ORDER BY site_eui) as row_num,
			COUNT(*) OVER (PARTITION BY property_type) as total_rows
		FROM buildings
)
	WHERE 
		(total_rows % 2 = 1 AND row_num = (total_rows + 1) / 2)
		OR
		(total_rows % 2 = 0 AND row_num IN (total_rows / 2, total_rows / 2 + 1))
	GROUP BY property_type
),
star_median AS (
	SELECT
		property_type,
		MAX(total_rows) as building_count,
		ROUND(AVG(energy_star_score), 1) as median_energy_star_score
	FROM (
		SELECT
			property_type,
			energy_star_score,
			ROW_NUMBER() OVER (PARTITION BY property_type ORDER BY energy_star_score) as row_num,
			COUNT(*) OVER (PARTITION BY property_type) as total_rows
		FROM buildings
)
	WHERE 
		(total_rows % 2 = 1 AND row_num = (total_rows + 1) / 2)
		OR
		(total_rows % 2 = 0 AND row_num IN (total_rows / 2, total_rows / 2 + 1))
	GROUP BY property_type
)
SELECT
    eui_median.property_type,
    eui_median.building_count,
    eui_median.median_eui,
    star_median.median_energy_star_score
FROM eui_median
JOIN star_median ON eui_median.property_type = star_median.property_type
ORDER BY eui_median.median_eui DESC;