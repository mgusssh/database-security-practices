-- Проверка видимости строк по политикам RLS.
-- SET SESSION AUTHORIZATION задаёт проверяемую роль сеанса.
\echo 'Практика 6 / сотрудник Alice'
SET SESSION AUTHORIZATION dev_alice;
SELECT current_user,session_user;
SELECT count(*) AS visible_tasks FROM app.tasks;  -- Ожидается 2
SELECT count(*) AS visible_users FROM app.users;   -- Ожидается 1
SELECT count(*) AS visible_comments FROM app.comments; -- Ожидается 2
SELECT count(*) AS visible_internal_comments FROM app.comments WHERE is_internal; -- Ожидается 0
RESET SESSION AUTHORIZATION;

\echo 'Практика 6 / менеджер Bob'
SET SESSION AUTHORIZATION pm_bob;
SELECT current_user,session_user;
SELECT count(*) AS visible_tasks FROM app.tasks;  -- Ожидается 8 для проектов отдела Bob
SELECT count(*) AS visible_projects FROM app.projects; -- Ожидается 2
SELECT count(*) AS visible_users FROM app.users; -- Ожидается 3
SELECT count(*) AS visible_comments FROM app.comments; -- Ожидается 5
SELECT count(*) AS visible_internal_comments FROM app.comments WHERE is_internal; -- Ожидается 1
RESET SESSION AUTHORIZATION;

\echo 'Практика 6 / администратор приложения Diana'
SET SESSION AUTHORIZATION admin_diana;
SELECT current_user,session_user;
SELECT count(*) AS visible_tasks FROM app.tasks; -- Ожидается 10
SELECT count(*) AS visible_users FROM app.users; -- Ожидается 5
SELECT count(*) AS visible_comments FROM app.comments; -- Ожидается 5
SELECT count(*) AS visible_access_logs FROM app.access_logs; -- Ожидается 2
RESET SESSION AUTHORIZATION;
