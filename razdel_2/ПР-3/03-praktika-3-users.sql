-- Тестовые роли практики 3.

SET password_encryption = 'scram-sha-256';
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='user_scram') THEN CREATE ROLE user_scram LOGIN; END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='user_md5') THEN CREATE ROLE user_md5 LOGIN; END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='user_alice') THEN CREATE ROLE user_alice LOGIN; END IF;
END $$;

-- Проверка типа верификатора:
SELECT usename,
       CASE WHEN passwd LIKE 'md5%' THEN 'md5'
            WHEN passwd LIKE 'SCRAM-SHA-256$%' THEN 'scram-sha-256'
            WHEN passwd IS NULL THEN 'без пароля' ELSE 'иной/недоступен' END AS verifier_type
FROM pg_shadow
WHERE usename IN ('user_scram','user_md5','user_alice')
ORDER BY usename;