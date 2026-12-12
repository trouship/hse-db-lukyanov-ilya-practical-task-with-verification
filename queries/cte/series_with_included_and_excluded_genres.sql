-- name: Сериалы с фильтром жанра на включение и исключение
WITH included_series AS (
    SELECT DISTINCT sg.series_id
    FROM series_tracker.series_genres sg
    JOIN series_tracker.genres g
        ON g.id = sg.genre_id
    WHERE g.name in ('Фантастика')
),
excluded_series AS (
    SELECT DISTINCT sg.series_id
    FROM series_tracker.series_genres sg
    JOIN series_tracker.genres g
        ON g.id = sg.genre_id
    WHERE g.name in ('Триллер')
),
series_genres_agg AS (
    SELECT
        sg.series_id,
        STRING_AGG(g.name, ', ' ORDER BY g.name) AS genres_list
    FROM series_tracker.series_genres sg
    JOIN series_tracker.genres g
        ON g.id = sg.genre_id
    GROUP BY sg.series_id
)
SELECT
    s.id,
    s.title,
    s.release_date,
    sga.genres_list
FROM series_tracker.series s
INNER JOIN included_series inc
    ON inc.series_id = s.id
LEFT JOIN excluded_series exc
    ON exc.series_id = s.id
LEFT JOIN series_genres_agg sga
    ON sga.series_id = s.id
WHERE s.is_hidden = false
  AND exc.series_id IS NULL
ORDER BY s.release_date DESC, s.id;