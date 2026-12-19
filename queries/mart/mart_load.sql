ROLLBACK;

BEGIN;

-- Очистка витрины перед полной перезагрузкой
TRUNCATE TABLE
    mart.fact_series_tracking,
    mart.bridge_series_genre,
    mart.bridge_series_country,
    mart.bridge_series_platform,
    mart.dim_user,
    mart.dim_series,
    mart.dim_date,
    mart.dim_watch_status,
    mart.dim_release_status,
    mart.dim_genre,
    mart.dim_country,
    mart.dim_platform
RESTART IDENTITY CASCADE;

-- ==================== ЗАГРУЗКА ОСНОВНЫХ ИЗМЕРЕНИЙ ====================

INSERT INTO mart.dim_user (
    user_id, username, role_code, role_name, is_blocked, registered_at
)
SELECT
    u.id,
    u.username,
    r.code,
    r.name,
    u.is_blocked,
    u.created_at
FROM series_tracker.users u
INNER JOIN series_tracker.roles r
    ON r.id = u.role_id;

INSERT INTO mart.dim_series (
    series_id, title, release_date, release_year,
    episodes_count, is_hidden, age_rating_code, min_age
)
SELECT
    s.id,
    s.title,
    s.release_date,
    EXTRACT(YEAR FROM s.release_date)::smallint,
    s.episodes_count,
    s.is_hidden,
    ar.code,
    ar.min_age
FROM series_tracker.series s
LEFT JOIN series_tracker.age_ratings ar
    ON ar.id = s.age_rating_id;

INSERT INTO mart.dim_watch_status (watch_status_id, code, name)
VALUES (NULL, 'none', 'Без статуса');

INSERT INTO mart.dim_watch_status (watch_status_id, code, name)
SELECT ws.id, ws.code, ws.name
FROM series_tracker.watch_statuses ws;

INSERT INTO mart.dim_release_status (release_status_id, code, name)
VALUES (NULL, 'none', 'Без статуса');

INSERT INTO mart.dim_release_status (release_status_id, code, name)
SELECT rs.id, rs.code, rs.name
FROM series_tracker.release_statuses rs;

INSERT INTO mart.dim_date (
    full_date, day, month, month_name, quarter, year, day_of_week
)
SELECT
    d AS full_date,
    EXTRACT(DAY FROM d)::smallint AS day,
    EXTRACT(MONTH FROM d)::smallint AS month,
    CASE EXTRACT(MONTH FROM d)::smallint
        WHEN 1 THEN 'Январь'
        WHEN 2 THEN 'Февраль'
        WHEN 3 THEN 'Март'
        WHEN 4 THEN 'Апрель'
        WHEN 5 THEN 'Май'
        WHEN 6 THEN 'Июнь'
        WHEN 7 THEN 'Июль'
        WHEN 8 THEN 'Август'
        WHEN 9 THEN 'Сентябрь'
        WHEN 10 THEN 'Октябрь'
        WHEN 11 THEN 'Ноябрь'
        WHEN 12 THEN 'Декабрь'
    END AS month_name,
    EXTRACT(QUARTER FROM d)::smallint AS quarter,
    EXTRACT(YEAR FROM d)::smallint AS year,
    CASE EXTRACT(ISODOW FROM d)::smallint
        WHEN 1 THEN 'Понедельник'
        WHEN 2 THEN 'Вторник'
        WHEN 3 THEN 'Среда'
        WHEN 4 THEN 'Четверг'
        WHEN 5 THEN 'Пятница'
        WHEN 6 THEN 'Суббота'
        WHEN 7 THEN 'Воскресенье'
    END AS day_of_week
FROM (
    SELECT DISTINCT
        GREATEST(usws.created_at, usr.created_at)::date AS d
    FROM series_tracker.user_series_watch_statuses usws
    FULL OUTER JOIN series_tracker.user_series_ratings usr
        ON usr.series_id = usws.series_id
       AND usr.user_id = usws.user_id
) dates
ORDER BY d;

-- ==================== ЗАГРУЗКА МНОГОЗНАЧНЫХ ИЗМЕРЕНИЙ ====================

INSERT INTO mart.dim_genre (genre_id, name)
SELECT g.id, g.name
FROM series_tracker.genres g;

INSERT INTO mart.dim_country (country_id, name, iso_code)
SELECT c.id, c.name, c.iso_code
FROM series_tracker.countries c;

INSERT INTO mart.dim_platform (platform_id, name, url)
SELECT p.id, p.name, p.url
FROM series_tracker.platforms p;

-- ==================== ЗАГРУЗКА BRIDGE-ТАБЛИЦ ====================

INSERT INTO mart.bridge_series_genre (series_key, genre_key)
SELECT ds.series_key, dg.genre_key
FROM series_tracker.series_genres sg
INNER JOIN mart.dim_series ds
    ON ds.series_id = sg.series_id
INNER JOIN mart.dim_genre dg
    ON dg.genre_id = sg.genre_id;

INSERT INTO mart.bridge_series_country (series_key, country_key)
SELECT ds.series_key, dc.country_key
FROM series_tracker.series_countries sc
INNER JOIN mart.dim_series ds
    ON ds.series_id = sc.series_id
INNER JOIN mart.dim_country dc
    ON dc.country_id = sc.country_id;

INSERT INTO mart.bridge_series_platform (series_key, platform_key)
SELECT ds.series_key, dp.platform_key
FROM series_tracker.series_platforms sp
INNER JOIN mart.dim_series ds
    ON ds.series_id = sp.series_id
INNER JOIN mart.dim_platform dp
    ON dp.platform_id = sp.platform_id;

-- ==================== ЗАГРУЗКА ТАБЛИЦЫ ФАКТОВ ====================

WITH user_events AS (
    SELECT
        COALESCE(usws.user_id, usr.user_id) AS user_id,
        COALESCE(usws.series_id, usr.series_id) AS series_id,
        usws.watch_status_id,
        usr.score,
        GREATEST(usws.created_at, usr.created_at)::date AS event_date
    FROM series_tracker.user_series_watch_statuses usws
    FULL OUTER JOIN series_tracker.user_series_ratings usr
        ON usr.series_id = usws.series_id
       AND usr.user_id = usws.user_id
)
INSERT INTO mart.fact_series_tracking (
    user_key,
    series_key,
    date_key,
    watch_status_key,
    release_status_key,
    score,
    is_rated,
    is_completed,
    days_since_release
)
SELECT
    du.user_key,
    ds.series_key,
    dd.date_key,
    COALESCE(dws.watch_status_key, dws_none.watch_status_key) AS watch_status_key,
    COALESCE(drs.release_status_key, drs_none.release_status_key) AS release_status_key,
    e.score,
    CASE WHEN e.score IS NOT NULL THEN 1 ELSE 0 END AS is_rated,
    CASE WHEN dws.code = 'completed' THEN 1 ELSE 0 END AS is_completed,
    CASE
        WHEN ds.release_date IS NOT NULL
        THEN (e.event_date - ds.release_date)
        ELSE NULL
    END AS days_since_release
FROM user_events e
INNER JOIN mart.dim_user du
    ON du.user_id = e.user_id
INNER JOIN mart.dim_series ds
    ON ds.series_id = e.series_id
INNER JOIN mart.dim_date dd
    ON dd.full_date = e.event_date
INNER JOIN mart.dim_watch_status dws_none
    ON dws_none.code = 'none'
INNER JOIN mart.dim_release_status drs_none
    ON drs_none.code = 'none'
LEFT JOIN mart.dim_watch_status dws
    ON dws.watch_status_id = e.watch_status_id
LEFT JOIN LATERAL (
    SELECT srs.release_status_id
    FROM series_tracker.series_release_statuses srs
    WHERE srs.series_id = e.series_id
      AND srs.effective_date <= e.event_date
    ORDER BY srs.effective_date DESC
    LIMIT 1
) latest_rs ON true
LEFT JOIN mart.dim_release_status drs
    ON drs.release_status_id = latest_rs.release_status_id;

COMMIT;
