-- Права приложения для учебной базы security_lab.
-- Роль общая для кластера. При совпадении имени скрипт остановится.
BEGIN;
DO $$ BEGIN
 IF current_database() <> 'security_lab' THEN
   RAISE EXCEPTION 'Подключитесь к security_lab';
 END IF;
 IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='web_app_demo') THEN
   RAISE EXCEPTION 'Роль web_app_demo уже существует. Проверьте её перед настройкой';
 END IF;
 CREATE ROLE web_app_demo LOGIN;
END $$;
REVOKE ALL ON SCHEMA injection_lab FROM PUBLIC;
GRANT USAGE ON SCHEMA injection_lab TO web_app_demo;
GRANT SELECT ON injection_lab.users TO web_app_demo;
GRANT SELECT ON injection_lab.tasks TO web_app_demo;
GRANT UPDATE (status) ON injection_lab.tasks TO web_app_demo;
COMMIT;

SELECT grantee,table_schema,table_name,privilege_type
FROM information_schema.role_table_grants
WHERE grantee='web_app_demo'
ORDER BY table_name,privilege_type;
-- Ожидается: users SELECT; tasks SELECT и UPDATE. Без INSERT/DELETE/DDL.
-- Права на отдельные столбцы отображаются в column_privileges:
SELECT grantee,table_name,column_name,privilege_type
FROM information_schema.column_privileges
WHERE grantee='web_app_demo' AND table_schema='injection_lab'
ORDER BY table_name,column_name,privilege_type;
SELECT has_column_privilege('web_app_demo','injection_lab.tasks','status','UPDATE') AS may_update_status,
       has_table_privilege('web_app_demo','injection_lab.tasks','DELETE') AS may_delete_tasks;
-- Ожидается: true, false.
