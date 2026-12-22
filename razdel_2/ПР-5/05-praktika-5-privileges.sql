-- Практика 5. 
BEGIN;
DO $$ BEGIN
 IF current_database() <> 'corporate_tasks' THEN RAISE EXCEPTION 'Подключитесь к corporate_tasks'; END IF;
END $$;
-- Сначала очистка прав учебных ролей в схеме app, затем новая настройка.
DO $$ BEGIN
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='app_read_main') THEN CREATE ROLE app_read_main NOLOGIN; END IF;
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='app_comments_full') THEN CREATE ROLE app_comments_full NOLOGIN; END IF;
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='app_history_write') THEN CREATE ROLE app_history_write NOLOGIN; END IF;
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='app_access_log_write') THEN CREATE ROLE app_access_log_write NOLOGIN; END IF;
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='app_project_write') THEN CREATE ROLE app_project_write NOLOGIN; END IF;
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='app_full_access') THEN CREATE ROLE app_full_access NOLOGIN; END IF;
END $$;

REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA app FROM
 app_user, app_manager, app_admin,
 app_read_all, app_read_reference, app_task_worker, app_internal_comments,
 app_history_read, app_audit_read,
 app_connect, app_read_main, app_comments_full, app_history_write,
 app_access_log_write, app_project_write, app_full_access;
REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA app FROM
 app_user, app_manager, app_admin,
 app_read_all, app_read_reference, app_task_worker, app_internal_comments,
 app_history_read, app_audit_read, app_connect, app_read_main, app_comments_full, app_history_write,
 app_access_log_write, app_project_write, app_full_access;
REVOKE ALL ON SCHEMA app FROM app_user, app_manager, app_admin,
 app_read_all, app_read_reference, app_task_worker, app_internal_comments,
 app_history_read, app_audit_read, app_connect, app_read_main,
 app_comments_full, app_history_write, app_access_log_write, app_project_write, app_full_access;

-- Права на подключение и схему.
GRANT CONNECT ON DATABASE corporate_tasks TO app_connect;
GRANT USAGE ON SCHEMA app TO app_connect;
GRANT app_connect TO app_read_all, app_user;
GRANT USAGE ON SCHEMA app TO app_manager, app_admin;

-- Роли-контейнеры. Чувствительный password_hash не читается рабочими ролями.
GRANT SELECT ON app.departments, app.positions TO app_read_reference;
GRANT SELECT ON app.projects, app.tasks TO app_read_all;
GRANT SELECT (user_id, username, email, full_name, department_id, position_id, is_active, created_at, updated_at)
 ON app.users TO app_read_all;

GRANT SELECT (user_id, username, email, full_name, department_id, position_id, is_active, created_at, updated_at)
 ON app.users TO app_read_main;
GRANT SELECT ON app.comments TO app_task_worker;
GRANT INSERT (task_id,user_id,content) ON app.comments TO app_task_worker;
GRANT USAGE ON SEQUENCE app.comments_comment_id_seq TO app_task_worker;
GRANT SELECT ON app.tasks, app.projects TO app_task_worker;
GRANT INSERT (project_id,title,description,status,priority,assignee_id,created_by,estimated_hours,due_date)
 ON app.tasks TO app_task_worker;
GRANT UPDATE (status,actual_hours,updated_at) ON app.tasks TO app_task_worker;
GRANT USAGE ON SEQUENCE app.tasks_task_id_seq TO app_task_worker;
GRANT SELECT, INSERT, UPDATE, DELETE ON app.comments TO app_comments_full;
GRANT USAGE, SELECT ON SEQUENCE app.comments_comment_id_seq TO app_comments_full;
GRANT SELECT ON app.task_history TO app_history_read;
GRANT INSERT ON app.task_history TO app_history_write;
GRANT USAGE ON SEQUENCE app.task_history_history_id_seq TO app_history_write;
GRANT INSERT ON app.access_logs TO app_access_log_write;
GRANT USAGE ON SEQUENCE app.access_logs_log_id_seq TO app_access_log_write;
GRANT SELECT ON app.access_logs TO app_audit_read;

-- Менеджерские контейнеры.
GRANT SELECT ON app.projects TO app_project_write;
GRANT INSERT (name,description,owner_id,department_id,status,budget,start_date,end_date)
 ON app.projects TO app_project_write;
GRANT UPDATE (name,description,department_id,status,budget,start_date,end_date)
 ON app.projects TO app_project_write;
GRANT USAGE ON SEQUENCE app.projects_project_id_seq TO app_project_write;
GRANT SELECT, INSERT, UPDATE, DELETE ON app.tasks TO app_manager;
GRANT USAGE, SELECT ON SEQUENCE app.tasks_task_id_seq TO app_manager;
GRANT app_comments_full TO app_manager;
GRANT SELECT, INSERT ON app.task_history TO app_manager;
GRANT USAGE, SELECT ON SEQUENCE app.task_history_history_id_seq TO app_manager;
GRANT SELECT ON app.departments, app.positions TO app_user;
GRANT app_read_main, app_task_worker, app_history_read, app_history_write,
 app_access_log_write TO app_user;
GRANT app_history_read TO app_manager;
GRANT app_internal_comments, app_project_write TO app_manager;
GRANT app_read_all, app_audit_read TO app_admin;

-- Обычный пользователь читает разрешённые столбцы, может менять только профильные поля.
GRANT SELECT (user_id,username,email,full_name,department_id,position_id,is_active,created_at,updated_at)
 ON app.users TO app_user;
GRANT UPDATE (email,full_name,updated_at) ON app.users TO app_user;
GRANT SELECT ON app.comments TO app_user;
GRANT INSERT (task_id,user_id,content) ON app.comments TO app_user;
GRANT UPDATE (content) ON app.comments TO app_user;
GRANT DELETE ON app.comments TO app_user;
GRANT USAGE ON SEQUENCE app.comments_comment_id_seq TO app_user;

-- Роль app_full_access для административного доступа к данным в схеме.
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA app TO app_full_access;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA app TO app_full_access;
GRANT CREATE ON SCHEMA app TO app_admin;
GRANT app_full_access TO app_admin;
GRANT USAGE, SELECT, UPDATE ON ALL SEQUENCES IN SCHEMA app TO app_admin;

-- DEFAULT PRIVILEGES действуют только для объектов, которые создаёт app_admin.
-- Новые объекты, созданные другим владельцем, требуют отдельного ALTER DEFAULT PRIVILEGES.
ALTER DEFAULT PRIVILEGES FOR ROLE app_admin IN SCHEMA app
 GRANT SELECT ON TABLES TO app_read_reference;
ALTER DEFAULT PRIVILEGES FOR ROLE app_admin IN SCHEMA app
 GRANT ALL PRIVILEGES ON TABLES TO app_full_access;
ALTER DEFAULT PRIVILEGES FOR ROLE app_admin IN SCHEMA app
 GRANT USAGE, SELECT ON SEQUENCES TO app_task_worker;
ALTER DEFAULT PRIVILEGES FOR ROLE app_admin IN SCHEMA app
 GRANT ALL PRIVILEGES ON SEQUENCES TO app_full_access;

-- Администратор приложения намеренно НЕ получает CREATEDB, CREATEROLE,
-- SUPERUSER или WITH GRANT OPTION: это полномочия уровня всего кластера.

-- Описания ролей-контейнеров.
COMMENT ON ROLE app_connect IS 'Подключение и использование схемы';
COMMENT ON ROLE app_read_reference IS 'Чтение справочников';
COMMENT ON ROLE app_read_main IS 'Чтение основных данных без хеша пароля';
COMMENT ON ROLE app_task_worker IS 'Работа с задачами';
COMMENT ON ROLE app_comments_full IS 'Управление комментариями';
COMMENT ON ROLE app_project_write IS 'Управление проектами без удаления';
COMMENT ON ROLE app_history_read IS 'Чтение истории';
COMMENT ON ROLE app_history_write IS 'Запись истории';
COMMENT ON ROLE app_access_log_write IS 'Запись журнала доступа';
COMMENT ON ROLE app_audit_read IS 'Чтение журнала доступа';
COMMENT ON ROLE app_full_access IS 'Полный доступ к объектам приложения';
COMMIT;

-- Сводка текущих привилегий.
SELECT grantee,table_name,array_agg(privilege_type ORDER BY privilege_type) AS privileges
FROM information_schema.role_table_grants
WHERE table_schema='app' AND grantee IN ('app_user','app_manager','app_admin')
GROUP BY grantee,table_name ORDER BY grantee,table_name;
SELECT defaclrole::regrole AS creator,defaclnamespace::regnamespace AS schema,
       defaclobjtype,defaclacl FROM pg_default_acl
WHERE defaclnamespace='app'::regnamespace;
