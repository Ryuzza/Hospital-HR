-- =====================================================================
-- LabReadOnlyUser.sql  -  Hospital HR, Stage C (integration, method B)
-- Run on the LAB database (the system we received: database "hospital"),
-- NOT on the HR database.
--
-- The HR database reads the lab tables through postgres_fdw. It connects
-- with this role, which can only SELECT. The lab keeps full ownership of
-- its data; HR can never change it.
--
-- Before running: replace REPLACE_WITH_LAB_READER_PASSWORD with a private
-- password in a local copy. Do not commit the real password.
-- =====================================================================

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'lab_reader') THEN
        CREATE ROLE lab_reader LOGIN PASSWORD 'REPLACE_WITH_LAB_READER_PASSWORD';
    END IF;
END $$;

GRANT CONNECT ON DATABASE hospital TO lab_reader;
GRANT USAGE ON SCHEMA public TO lab_reader;
GRANT SELECT ON public.patient, public.lab_technician, public.lab_order,
                public.lab_test, public.contains
      TO lab_reader;

-- Check: the role exists and has SELECT only
SELECT table_name, string_agg(privilege_type, ', ') AS privileges
FROM information_schema.role_table_grants
WHERE grantee = 'lab_reader'
GROUP BY table_name
ORDER BY table_name;
