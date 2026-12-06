-- name: Сериалы с оценками пользователями и текущим статусом
WITH latest_status_dates AS (
    SELECT
        srs.series_id,
        MAX(srs.effective_date) AS max_effective_date
    FROM series_tracker.series_release_statuses srs
    GROUP BY srs.series_id
),
latest_release_status AS (
    SELECT
        srs.series_id,
        rs.code AS release_status_code,
        rs.name AS release_status_name,
        srs.effective_date
    FROM series_tracker.series_release_statuses srs
    JOIN latest_status_dates lsd
        ON lsd.series_id = srs.series_id
       AND lsd.max_effective_date = srs.effective_date
    JOIN series_tracker.release_statuses rs
        ON rs.id = srs.release_status_id
),
series_rating_stats AS (
    SELECT
        usr.series_id,
        ROUND(AVG(usr.score), 2) AS avg_score,
        COUNT(*) AS ratings_count
    FROM series_tracker.user_series_ratings usr
    GROUP BY usr.series_id
)
SELECT
    s.id,
    s.title,
    s.release_date,
    lrs.release_status_name,
    COALESCE(srs_stats.avg_score, 0) AS avg_score,
    COALESCE(srs_stats.ratings_count, 0) AS ratings_count
FROM series_tracker.series s
LEFT JOIN latest_release_status lrs
    ON lrs.series_id = s.id
LEFT JOIN series_rating_stats srs_stats
    ON srs_stats.series_id = s.id
WHERE s.is_hidden = false
ORDER BY avg_score DESC, s.id;