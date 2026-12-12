-- name: Рейтинг сериалов внутри жанра
SELECT
    g.name AS genre_name,
    s.id AS series_id,
    s.title,
    ROUND(AVG(usr.score), 2) AS series_avg_score,
    COUNT(usr.id) AS votes_count,
    DENSE_RANK() OVER (
        PARTITION BY g.id
        ORDER BY AVG(usr.score) DESC NULLS LAST, COUNT(usr.id) DESC
    ) AS rank_in_genre,
    ROUND(AVG(AVG(usr.score)) OVER (PARTITION BY g.id), 2) AS genre_avg_score
FROM series_tracker.genres g
INNER JOIN series_tracker.series_genres sg
    ON sg.genre_id = g.id
INNER JOIN series_tracker.series s
    ON s.id = sg.series_id
LEFT JOIN series_tracker.user_series_ratings usr
    ON usr.series_id = s.id
WHERE s.is_hidden = false
GROUP BY g.id, g.name, s.id, s.title
ORDER BY g.name, rank_in_genre, s.id;
