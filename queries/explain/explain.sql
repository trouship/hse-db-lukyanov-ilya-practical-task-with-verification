DROP INDEX IF EXISTS series_tracker.idx_srs_series_date;
DROP INDEX IF EXISTS series_tracker.idx_usr_series_id;
DROP INDEX IF EXISTS series_tracker.idx_series_not_hidden;
CREATE INDEX idx_srs_series_date ON series_tracker.series_release_statuses (series_id, effective_date DESC) INCLUDE (release_status_id);
CREATE INDEX idx_usr_series_id ON series_tracker.user_series_ratings (series_id) INCLUDE (score);
CREATE INDEX idx_series_not_hidden ON series_tracker.series (id) INCLUDE (title, release_date) WHERE is_hidden = false;

-- name: Сериалы с оценками пользователями и текущим статусом
EXPLAIN ANALYZE WITH latest_release_status AS (
    SELECT DISTINCT ON (srs.series_id)
        srs.series_id,
        rs.code AS release_status_code,
        rs.name AS release_status_name,
        srs.effective_date
    FROM series_tracker.series_release_statuses srs
    JOIN series_tracker.release_statuses rs
        ON rs.id = srs.release_status_id
    ORDER BY srs.series_id, srs.effective_date DESC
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