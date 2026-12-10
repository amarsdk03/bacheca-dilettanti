-- SQL identities for a disposable PostgreSQL cluster. Only its bootstrap user logs in.
CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE ROLE service_role NOLOGIN BYPASSRLS;
CREATE ROLE authenticator NOLOGIN NOINHERIT;
CREATE ROLE dashboard_user NOLOGIN;
CREATE ROLE supabase_admin NOLOGIN;
CREATE ROLE supabase_auth_admin NOLOGIN NOINHERIT;
CREATE ROLE supabase_storage_admin NOLOGIN NOINHERIT;
GRANT anon, authenticated, service_role TO authenticator WITH INHERIT FALSE;
GRANT authenticator TO supabase_storage_admin WITH INHERIT FALSE;
GRANT anon, authenticated, service_role, authenticator TO postgres WITH ADMIN OPTION;
