-- Практика 6. 
BEGIN;
DO $$ BEGIN
 IF current_database() <> 'corporate_tasks' THEN
   RAISE EXCEPTION 'Подключитесь к corporate_tasks';
 END IF;
 IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='app'
            AND tablename IN ('tasks','comments','projects','users','task_history')) THEN
   RAISE EXCEPTION 'Политики уже существуют. Проверьте их перед повторным запуском';
 END IF;
END $$;

CREATE OR REPLACE FUNCTION app.get_current_user_id()
RETURNS integer
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = pg_catalog, app
AS $$
  SELECT u.user_id FROM app.users AS u WHERE u.db_role_name = session_user AND u.is_active
$$;

CREATE OR REPLACE FUNCTION app.get_current_department_id()
RETURNS integer
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = pg_catalog, app
AS $$
  SELECT u.department_id FROM app.users AS u WHERE u.user_id = app.get_current_user_id()
$$;

CREATE OR REPLACE FUNCTION app.is_project_manager(p_project_id integer)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = pg_catalog, app
AS $$
  SELECT EXISTS (
    SELECT 1 FROM app.projects AS p
    WHERE p.project_id = p_project_id
      AND (p.owner_id = app.get_current_user_id()
           OR p.department_id = app.get_current_department_id())
  )
$$;

-- Функции читают строки, необходимые для проверки личности/владения проектом.
-- Владелец таблиц app_owner обходит RLS внутри SECURITY DEFINER,
-- иначе проверка пользователя сама попала бы под фильтр users/projects.
ALTER FUNCTION app.get_current_user_id() OWNER TO app_owner;
ALTER FUNCTION app.get_current_department_id() OWNER TO app_owner;
ALTER FUNCTION app.is_project_manager(integer) OWNER TO app_owner;

REVOKE ALL ON FUNCTION app.get_current_user_id() FROM PUBLIC;
REVOKE ALL ON FUNCTION app.get_current_department_id() FROM PUBLIC;
REVOKE ALL ON FUNCTION app.is_project_manager(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.get_current_user_id() TO app_user,app_manager,app_admin;
GRANT EXECUTE ON FUNCTION app.get_current_department_id() TO app_manager,app_admin;
GRANT EXECUTE ON FUNCTION app.is_project_manager(integer) TO app_user,app_manager,app_admin;

-- ЗАДАЧИ: базовые ACL от Практики 5 обязательны в дополнение к RLS.
ALTER TABLE app.tasks ENABLE ROW LEVEL SECURITY;
CREATE POLICY tasks_user_select ON app.tasks FOR SELECT TO app_user
 USING (assignee_id=app.get_current_user_id());
CREATE POLICY tasks_user_insert ON app.tasks FOR INSERT TO app_user
 WITH CHECK (assignee_id=app.get_current_user_id() AND created_by=app.get_current_user_id());
CREATE POLICY tasks_user_update ON app.tasks FOR UPDATE TO app_user
 USING (assignee_id=app.get_current_user_id())
 WITH CHECK (assignee_id=app.get_current_user_id());
-- Политика разрешает только свои строки при наличии отдельного GRANT DELETE.
-- В практике 5 сотруднику DELETE задач не выдаётся.
CREATE POLICY tasks_user_delete ON app.tasks FOR DELETE TO app_user
 USING (assignee_id=app.get_current_user_id());
CREATE POLICY tasks_manager_select ON app.tasks FOR SELECT TO app_manager
 USING (assignee_id=app.get_current_user_id() OR app.is_project_manager(project_id));
CREATE POLICY tasks_manager_insert ON app.tasks FOR INSERT TO app_manager
 WITH CHECK (app.is_project_manager(project_id));
CREATE POLICY tasks_manager_update ON app.tasks FOR UPDATE TO app_manager
 USING (app.is_project_manager(project_id)) WITH CHECK (app.is_project_manager(project_id));
CREATE POLICY tasks_manager_delete ON app.tasks FOR DELETE TO app_manager
 USING (app.is_project_manager(project_id));
CREATE POLICY tasks_admin_all ON app.tasks FOR ALL TO app_admin
 USING (true) WITH CHECK (true);

-- КОММЕНТАРИИ: пользователи видят свои комментарии и обычные комментарии
-- к своим задачам. Пользователь не может создавать внутреннюю заметку.
ALTER TABLE app.comments ENABLE ROW LEVEL SECURITY;
CREATE POLICY comments_user_select ON app.comments FOR SELECT TO app_user
 USING (
   NOT is_internal AND (
     user_id=app.get_current_user_id()
     OR EXISTS (
       SELECT 1 FROM app.tasks t WHERE t.task_id=comments.task_id
         AND t.assignee_id=app.get_current_user_id())
   )
 );
CREATE POLICY comments_user_insert ON app.comments FOR INSERT TO app_user
 WITH CHECK (
   user_id=app.get_current_user_id() AND NOT is_internal
   AND EXISTS (SELECT 1 FROM app.tasks t WHERE t.task_id=comments.task_id
               AND t.assignee_id=app.get_current_user_id())
 );
CREATE POLICY comments_user_update ON app.comments FOR UPDATE TO app_user
 USING (user_id=app.get_current_user_id())
 WITH CHECK (user_id=app.get_current_user_id() AND NOT is_internal);
CREATE POLICY comments_user_delete ON app.comments FOR DELETE TO app_user
 USING (user_id=app.get_current_user_id());
CREATE POLICY comments_manager_select ON app.comments FOR SELECT TO app_manager USING (true);
CREATE POLICY comments_manager_insert ON app.comments FOR INSERT TO app_manager WITH CHECK (true);
CREATE POLICY comments_manager_update ON app.comments FOR UPDATE TO app_manager USING (true) WITH CHECK (true);
CREATE POLICY comments_manager_delete ON app.comments FOR DELETE TO app_manager USING (true);
CREATE POLICY comments_admin_all ON app.comments FOR ALL TO app_admin USING (true) WITH CHECK (true);

-- ПРОЕКТЫ: сотрудник видит проекты, где он владелец или исполнитель задачи;
-- менеджер видит проекты своего отдела и может менять только принадлежащие
-- своему отделу/ему проекты; администратор имеет полный доступ.
ALTER TABLE app.projects ENABLE ROW LEVEL SECURITY;
CREATE POLICY projects_user_select ON app.projects FOR SELECT TO app_user
 USING (owner_id=app.get_current_user_id() OR EXISTS (
   SELECT 1 FROM app.tasks t WHERE t.project_id=projects.project_id
     AND t.assignee_id=app.get_current_user_id()));
CREATE POLICY projects_manager_select ON app.projects FOR SELECT TO app_manager
 USING (owner_id=app.get_current_user_id() OR department_id=app.get_current_department_id());
CREATE POLICY projects_manager_insert ON app.projects FOR INSERT TO app_manager
 WITH CHECK (owner_id=app.get_current_user_id()
             AND department_id=app.get_current_department_id());
CREATE POLICY projects_manager_update ON app.projects FOR UPDATE TO app_manager
 USING (owner_id=app.get_current_user_id() OR department_id=app.get_current_department_id())
 WITH CHECK (owner_id=app.get_current_user_id() OR department_id=app.get_current_department_id());
CREATE POLICY projects_admin_all ON app.projects FOR ALL TO app_admin USING (true) WITH CHECK (true);

-- ПОЛЬЗОВАТЕЛИ: сотрудник видит и меняет только собственную несекретную запись;
-- менеджер читает записи своего отдела; администратор управляет всеми.
ALTER TABLE app.users ENABLE ROW LEVEL SECURITY;
CREATE POLICY users_user_select ON app.users FOR SELECT TO app_user
 USING (user_id=app.get_current_user_id());
CREATE POLICY users_user_update ON app.users FOR UPDATE TO app_user
 USING (user_id=app.get_current_user_id()) WITH CHECK (user_id=app.get_current_user_id());
CREATE POLICY users_manager_select ON app.users FOR SELECT TO app_manager
 USING (department_id=app.get_current_department_id());
CREATE POLICY users_admin_all ON app.users FOR ALL TO app_admin USING (true) WITH CHECK (true);

-- ИСТОРИЯ: менеджер читает историю проектов своего отдела/владения;
-- обычный пользователь может записать событие, но не читать/переписывать журнал.
ALTER TABLE app.task_history ENABLE ROW LEVEL SECURITY;
CREATE POLICY history_manager_select ON app.task_history FOR SELECT TO app_manager
 USING (EXISTS (SELECT 1 FROM app.tasks t WHERE t.task_id=task_history.task_id
                AND app.is_project_manager(t.project_id)));
CREATE POLICY history_manager_insert ON app.task_history FOR INSERT TO app_manager
 WITH CHECK (changed_by=app.get_current_user_id());
CREATE POLICY history_user_insert ON app.task_history FOR INSERT TO app_user
 WITH CHECK (changed_by=app.get_current_user_id());
CREATE POLICY history_admin_all ON app.task_history FOR ALL TO app_admin
 USING (true) WITH CHECK (true);

-- access_logs оставлена без RLS: ограничение обеспечивают права доступа (запись
-- пользовательским/менеджерским ролям, чтение только app_admin).
-- departments/positions — справочники без RLS, доступны на чтение по GRANT.

COMMIT;

-- Аудит включения RLS и состава политик.
SELECT schemaname,tablename,rowsecurity
FROM pg_tables WHERE schemaname='app' ORDER BY tablename;
SELECT schemaname,tablename,policyname,roles,cmd,qual,with_check
FROM pg_policies WHERE schemaname='app' ORDER BY tablename,policyname;
