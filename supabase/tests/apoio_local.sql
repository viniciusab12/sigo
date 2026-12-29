-- Só para testar em um PostgreSQL comum. NÃO execute no Supabase, que já tem estes objetos.
create schema extensions;
create schema auth;
create table auth.users (id uuid primary key, email text);
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
end;
$$;
