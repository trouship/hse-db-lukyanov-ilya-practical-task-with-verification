-- name: Карточка сериала
SELECT
    s.id,
    s.title,
    ar.code AS age_rating,
    c.name AS country_name,
    g.name AS genre_name,
    p.name AS platform_name,
    sp.url AS platform_url,
    per.full_name AS person_name,
    cr.name AS credit_role_name,
    sc.character_name,
    sc.billing_order
FROM series_tracker.series s
LEFT JOIN series_tracker.age_ratings ar
    ON ar.id = s.age_rating_id
LEFT JOIN series_tracker.series_countries scount
    ON scount.series_id = s.id
LEFT JOIN series_tracker.countries c
    ON c.id = scount.country_id
LEFT JOIN series_tracker.series_genres sg
    ON sg.series_id = s.id
LEFT JOIN series_tracker.genres g
    ON g.id = sg.genre_id
LEFT JOIN series_tracker.series_platforms sp
    ON sp.series_id = s.id
LEFT JOIN series_tracker.platforms p
    ON p.id = sp.platform_id
LEFT JOIN series_tracker.series_credits sc
    ON sc.series_id = s.id
LEFT JOIN series_tracker.persons per
    ON per.id = sc.person_id
LEFT JOIN series_tracker.credit_roles cr
    ON cr.id = sc.credit_role_id
WHERE s.is_hidden = false
ORDER BY s.id, sc.billing_order, per.full_name;