-- ==================== АНАЛИТИЧЕСКИЕ ЗАПРОСЫ ПО ВИТРИНЕ ====================

-- name: 1. Активность и средние оценки по жанрам (через bridge_series_genre)
SELECT
    dd.year,
    dd.month,
    dg.name AS genre_name,
    COUNT(f.tracking_key) AS tracking_count,
    SUM(f.is_rated) AS ratings_count,
    ROUND(AVG(f.score), 2) AS avg_score,
    SUM(f.is_completed) AS completed_count
FROM mart.fact_series_tracking f
INNER JOIN mart.dim_date dd
    ON dd.date_key = f.date_key
INNER JOIN mart.dim_series ds
    ON ds.series_key = f.series_key
INNER JOIN mart.bridge_series_genre bsg
    ON bsg.series_key = ds.series_key
INNER JOIN mart.dim_genre dg
    ON dg.genre_key = bsg.genre_key
WHERE ds.is_hidden = false
GROUP BY dd.year, dd.month, dg.name
ORDER BY avg_score DESC NULLS LAST, tracking_count DESC, dg.name;

-- name: 2. Распределение активности по странам выпуска и статусам просмотра (через bridge_series_country)
SELECT
    dc.name AS country_name,
    dws.name AS watch_status_name,
    COUNT(f.tracking_key) AS tracking_count,
    ROUND(AVG(f.score), 2) AS avg_score
FROM mart.fact_series_tracking f
INNER JOIN mart.dim_series ds
    ON ds.series_key = f.series_key
INNER JOIN mart.dim_watch_status dws
    ON dws.watch_status_key = f.watch_status_key
INNER JOIN mart.bridge_series_country bsc
    ON bsc.series_key = ds.series_key
INNER JOIN mart.dim_country dc
    ON dc.country_key = bsc.country_key
WHERE ds.is_hidden = false
GROUP BY dc.name, dws.name
ORDER BY tracking_count DESC, dc.name;

-- ==================== КОНТРОЛЬ ПОЛНОТЫ И АГРЕГАТОВ ====================

-- name: Сверка оценок и статусов между витриной mart и схемой series_tracker
SELECT
    'mart' AS source_schema,
    SUM(f.is_rated) AS ratings_count,
    COALESCE(SUM(f.score), 0) AS ratings_sum,
    ROUND(AVG(f.score), 2) AS avg_score,
    COUNT(*) FILTER (WHERE dws.code <> 'none') AS watch_statuses_count
FROM mart.fact_series_tracking f
INNER JOIN mart.dim_watch_status dws
    ON dws.watch_status_key = f.watch_status_key
UNION ALL
SELECT
    'series_tracker' AS source_schema,
    (SELECT COUNT(*) FROM series_tracker.user_series_ratings) AS ratings_count,
    (SELECT COALESCE(SUM(score), 0) FROM series_tracker.user_series_ratings) AS ratings_sum,
    (SELECT ROUND(AVG(score), 2) FROM series_tracker.user_series_ratings) AS avg_score,
    (SELECT COUNT(*) FROM series_tracker.user_series_watch_statuses) AS watch_statuses_count;
