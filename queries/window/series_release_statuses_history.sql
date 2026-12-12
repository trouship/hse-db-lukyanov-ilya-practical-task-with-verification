-- name: Хронология статусов выхода сериала
SELECT
    s.id AS series_id,
    s.title,
    rs.name AS release_status_name,
    srs.effective_date,
    LAG(rs.name) OVER (
        PARTITION BY srs.series_id
        ORDER BY srs.effective_date, srs.id
    ) AS prev_release_status,
    LAG(srs.effective_date) OVER (
        PARTITION BY srs.series_id
        ORDER BY srs.effective_date, srs.id
    ) AS prev_effective_date,
    srs.effective_date - LAG(srs.effective_date) OVER (
        PARTITION BY srs.series_id
        ORDER BY srs.effective_date, srs.id
    ) AS days_since_prev_status
FROM series_tracker.series_release_statuses srs
INNER JOIN series_tracker.series s
    ON s.id = srs.series_id
INNER JOIN series_tracker.release_statuses rs
    ON rs.id = srs.release_status_id
ORDER BY s.id, srs.effective_date, srs.id;
