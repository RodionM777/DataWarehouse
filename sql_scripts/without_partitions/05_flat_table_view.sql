CREATE OR ALTER VIEW FlatTable
AS
SELECT
    -- Fact
    u.usage_id,
    u.duration_minutes,
    u.machine_load,
    u.satisfaction_level,
    u.ingredient_used,
    u.use_count,

    -- Person
    p.pid,
    p.name,
    p.surname,
    p.is_current,

    -- Machine
    m.machine_serial,
    m.brand,
    m.model,
    m.type,
    m.max_load,
    CASE
        WHEN u.machine_load BETWEEN 0 AND 2 THEN '-2'
        WHEN u.machine_load BETWEEN 2 AND 4 THEN '2-4'
        WHEN u.machine_load BETWEEN 4 AND 7 THEN '4-7'
        WHEN u.machine_load BETWEEN 7 AND 10 THEN '7-10'
        WHEN u.machine_load > 10 THEN '10-'
    END AS machine_load_category,

    -- Ingredient
    i.name AS ingredient_name,
    i.brand AS ingredient_brand,
    i.intensity AS ingredient_intensity,
    CASE WHEN i.ingredient_id IS NOT NULL THEN 'Yes' ELSE 'No' END AS ingredient_used_label,

    -- Location
    l.district_name,
    l.postal_code,
    l.street_and_building_number,

    -- Date
    d.date AS usage_date,
    d.year AS usage_date_year,
    d.month AS usage_date_month,
    d.day_of_week AS usage_day_of_week,
    d.working_day,
    d.vacation,
    d.holiday,
    d.before_holiday,

    -- Time
    t.time_of_day,
    t.hour AS usage_hour,

    -- Duration Band (assuming a calculation or predefined values)
    CASE
        WHEN u.duration_minutes BETWEEN 0 AND 19 THEN '-19'
        WHEN u.duration_minutes BETWEEN 20 AND 39 THEN '20-39'
        WHEN u.duration_minutes BETWEEN 40 AND 59 THEN '40-59'
        WHEN u.duration_minutes BETWEEN 60 AND 79 THEN '60-79'
        WHEN u.duration_minutes BETWEEN 80 AND 99 THEN '80-99'
        WHEN u.duration_minutes BETWEEN 100 AND 119 THEN '100-119'
        WHEN u.duration_minutes >= 120 THEN '120-'
    END AS duration_band,

    -- Satisfaction Category
    CASE
        WHEN u.satisfaction_level BETWEEN 1 AND 2 THEN 'Dissatisfied (1-2)'
        WHEN u.satisfaction_level = 3 THEN 'Neutral (3)'
        WHEN u.satisfaction_level BETWEEN 4 AND 5 THEN 'Satisfied (4-5)'
    END AS satisfaction_category
FROM dbo.usage AS u
JOIN dbo.person AS p ON p.person_id = u.person_id
JOIN dbo.machine AS m ON m.machine_id = u.machine_id
LEFT JOIN dbo.ingredient AS i ON i.ingredient_id = u.ingredient_id
JOIN dbo.location AS l ON l.location_id = u.location_id
JOIN dbo.date AS d ON d.date_id = u.date_id
JOIN dbo.time AS t ON t.time_id = u.time_id;
GO