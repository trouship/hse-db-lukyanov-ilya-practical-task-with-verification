-- name: Список сериалов пользователя
SELECT
    u.username,
    s.id AS series_id,
    s.title AS series_title,
    ws.name AS watch_status,
    usws.created_at AS status_updated_at,
    usr.score AS user_score,
    CASE 
	    WHEN rel_s.id IS NOT NULL THEN rel.code 
    END AS relation_type,
    rel_s.title AS related_series_title
FROM series_tracker.user_series_watch_statuses usws
INNER JOIN series_tracker.users u
    ON u.id = usws.user_id
INNER JOIN series_tracker.series s
    ON s.id = usws.series_id
INNER JOIN series_tracker.watch_statuses ws
    ON ws.id = usws.watch_status_id
LEFT JOIN series_tracker.user_series_ratings usr
    ON usr.series_id = usws.series_id
   AND usr.user_id = usws.user_id
LEFT JOIN series_tracker.series_relations sr
    ON sr.series_id = s.id
LEFT JOIN series_tracker.relations rel
    ON rel.id = sr.relation_id
LEFT JOIN series_tracker.series rel_s
    ON rel_s.id = sr.related_series_id
   AND rel_s.is_hidden = false
WHERE u.id = 3 -- заданный id пользователя
  AND s.is_hidden = false
ORDER BY usws.created_at DESC, s.id;