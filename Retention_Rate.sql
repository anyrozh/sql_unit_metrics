WITH date_inform AS (
    SELECT
        cu.user_id,
        EXTRACT(MONTH FROM cu.reg_date)::int AS cohort_id,
        TRIM(TO_CHAR(cu.reg_date, 'Month')) || ' users' AS cohort_name,
        EXTRACT(month from action_date)::int as month_id,
        ca.action_type
    FROM cr_users cu
    JOIN cr_user_actions ca ON ca.user_id = cu.user_id
    WHERE EXTRACT(YEAR FROM cu.reg_date) = 2024
      AND EXTRACT(YEAR FROM ca.action_date) = 2024
),
user_activity AS (
    SELECT
        cohort_id,
        cohort_name,
        (month_id)::integer,
        user_id,
        MAX(CASE WHEN action_type = 'open_app' THEN 1 ELSE 0 END) AS was_open,
        MAX(CASE WHEN action_type IN ('manage_notes', 'manage_plants', 'set_reminder', 'view_articles', 'share_plants')
                 THEN 1 ELSE 0 END) AS was_key
    FROM date_inform
    WHERE month_id >= 1
    GROUP BY cohort_id, cohort_name, month_id, user_id
),
active_per_cohort_month AS (
    SELECT
        cohort_id,
        cohort_name,
        month_id,
        COUNT(user_id) FILTER(WHERE was_open = 1 AND was_key = 1)  AS active_users
    FROM user_activity
    GROUP BY cohort_id, cohort_name, month_id
),
total_users AS (
    SELECT
        EXTRACT(MONTH FROM reg_date)::int AS cohort_id,
        TRIM(TO_CHAR(reg_date, 'Month')) || ' users' AS cohort_name,
        COUNT(user_id) AS total_users
    FROM cr_users
    WHERE EXTRACT(YEAR FROM reg_date) = 2024
    GROUP BY cohort_id, cohort_name
) 
SELECT
    acm.cohort_id,
    acm.cohort_name,
    acm.month_id,
    acm.active_users,
    ROUND(
        CASE
            WHEN upc.total_users > 0 THEN 100.0 * acm.active_users / upc.total_users
            ELSE 0
        END, 1
    ) AS retention_rate
FROM active_per_cohort_month acm
JOIN total_users upc
  ON acm.cohort_id = upc.cohort_id AND acm.cohort_name = upc.cohort_name
ORDER BY acm.cohort_id, acm.month_id;