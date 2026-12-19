-- 1. Нарушение UNIQUE: дублирование email существующего пользователя (viewer1@example.com)
INSERT INTO series_tracker.users (username, email, password_hash, role_id)
VALUES ('viewer_dup', 'viewer1@example.com', 'hash_test', 1);

-- 2. Нарушение NOT NULL: пустое ФИО человека
INSERT INTO series_tracker.persons (full_name, birth_date)
VALUES (NULL, '1990-01-01');

-- 3. Нарушение FOREIGN KEY: привязка жанра к несуществующему сериалу
INSERT INTO series_tracker.series_genres (series_id, genre_id)
VALUES (999, 1);

-- 4. Нарушение составного PRIMARY KEY: повтор пары (series_id=1, genre_id=2)
INSERT INTO series_tracker.series_genres (series_id, genre_id)
VALUES (1, 2);

-- 5. Нарушение CHECK: оценка вне допустимого диапазона от 1 до 10
INSERT INTO series_tracker.user_series_ratings (series_id, user_id, score)
VALUES (2, 3, 11);

-- 6. Нарушение CHECK: связь сериала с самим собой (series_id = related_series_id)
INSERT INTO series_tracker.series_relations (series_id, related_series_id, relation_id)
VALUES (1, 1, 1);

-- 7. Нарушение CHECK: дата изменения раньше даты создания сериала
INSERT INTO series_tracker.series (title, created_by, created_at, updated_by, updated_at)
VALUES ('Тестовый сериал', 2, '2026-11-10 12:00+03', 2, '2026-11-09 12:00+03');

-- 8. Нарушение UNIQUE NULLS NOT DISTINCT: повтор режиссёра с character_name IS NULL
INSERT INTO series_tracker.series_credits (series_id, person_id, credit_role_id, character_name, billing_order)
VALUES (1, 1, 2, NULL, 2);

-- 9. Нарушение UNIQUE (series_id, effective_date): второй статус на уже занятую дату
INSERT INTO series_tracker.series_release_statuses (series_id, release_status_id, effective_date)
VALUES (1, 1, '2025-03-10');
