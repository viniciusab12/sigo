-- A API executa esta consulta ao iniciar, com a própria conexão.
-- Se vier alguma linha, a API não deve iniciar. Cada linha descreve um problema.
select 'o papel é superusuário ou ignora o RLS' as problema
from pg_roles where rolname = session_user and (rolsuper or rolbypassrls)
union all
select 'o papel herda privilégios sem assumir pos_user'
from pg_roles where rolname = session_user and rolinherit
union all
select 'o papel é dono, ou membro do dono, da tabela ' || c.relname
from pg_class c
where c.relnamespace = (select oid from pg_namespace where nspname = 'pos')
  and c.relkind in ('r', 'p') and pg_has_role(session_user, c.relowner, 'member')
union all
select 'a tabela ' || c.relname || ' está sem RLS'
from pg_class c
where c.relnamespace = (select oid from pg_namespace where nspname = 'pos')
  and c.relkind in ('r', 'p') and not c.relrowsecurity
union all
select 'o papel ' || r.rolname || ' acessa as chaves em pos_private'
from pg_roles r
where r.rolname in (session_user, 'pos_user')
  and exists (select 1 from pg_namespace where nspname = 'pos_private')
  and has_schema_privilege(r.rolname, 'pos_private', 'usage')
union all
select 'o esquema pos não existe ou está vazio'
where not exists (
  select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'pos' and c.relkind = 'r');
