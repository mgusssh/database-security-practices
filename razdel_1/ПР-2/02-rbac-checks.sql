-- Проверка прав и операций практики 2. Изменения тестовых строк откатываются.
-- SET SESSION AUTHORIZATION задаёт проверяемую роль сеанса.
\echo 'Практика 2 / сотрудник Bob: свои и неназначенные задачи, своя запись'
SET SESSION AUTHORIZATION bob;
SELECT current_user, session_user;
SELECT count(*) AS visible_tasks FROM app.tasks;       -- Ожидается 3
SELECT count(*) AS visible_users FROM app.users;        -- Ожидается 1
SELECT count(*) AS visible_projects FROM app.projects;  -- Ожидается 2
RESET SESSION AUTHORIZATION;

\echo 'Практика 2 / менеджер Alice: все задачи, удаление своих проектов'
SET SESSION AUTHORIZATION alice;
SELECT current_user, session_user;
SELECT count(*) AS visible_tasks FROM app.tasks;       -- Ожидается 10
SELECT count(*) AS visible_projects FROM app.projects;  -- Ожидается 2
SELECT has_table_privilege(current_user,'app.projects','DELETE') AS may_delete_projects; -- true; RLS ограничивает строки
SELECT has_table_privilege(current_user,'app.comments','DELETE') AS may_delete_comments; -- false
BEGIN;
INSERT INTO app.projects (name,owner_id,status) VALUES ('temporary manager check',1,'active') RETURNING project_id AS test_project_id \gset
INSERT INTO app.tasks (project_id,title,created_by) VALUES (:test_project_id,'temporary manager check',1) RETURNING task_id AS test_task_id \gset
DELETE FROM app.tasks WHERE task_id=:test_task_id; -- Ожидается удаление 1 строки своего проекта
DELETE FROM app.projects WHERE project_id=:test_project_id; -- Ожидается удаление 1 строки
DELETE FROM app.projects WHERE project_id=2; -- Ожидается 0 строк: проект принадлежит Bob
DELETE FROM app.tasks WHERE task_id=6; -- Ожидается 0 строк: задача относится к проекту Bob
ROLLBACK;
RESET SESSION AUTHORIZATION;

\echo 'Практика 2 / администратор Diana'
SET SESSION AUTHORIZATION diana;
SELECT current_user, session_user;
SELECT count(*) AS visible_tasks FROM app.tasks;        -- Ожидается 10
SELECT count(*) AS visible_users FROM app.users;         -- Ожидается 5
SELECT count(*) AS visible_access_logs FROM app.access_logs; -- Ожидается 2
RESET SESSION AUTHORIZATION;
