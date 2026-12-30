-- A API executa esta consulta ao iniciar, com a própria conexão.
-- Se vier alguma linha, a API não deve iniciar. Cada linha descreve um problema.
-- Ela lê a configuração. Quem prova que o isolamento funciona são os testes em supabase/tests.
with tabelas as (
  select c.oid, c.relname, c.relowner, c.relacl, c.relrowsecurity
  from pg_class c
  where c.relnamespace = (select oid from pg_namespace where nspname = 'pos') and c.relkind in ('r', 'p')
)
select 'o papel é superusuário ou ignora o RLS' as problema
from pg_roles where rolname = session_user and (rolsuper or rolbypassrls)
union all
select 'o papel herda privilégios sem assumir pos_user'
from pg_roles where rolname = session_user and rolinherit
union all
select 'o papel é dono, ou membro do dono, da tabela ' || t.relname
from tabelas t where pg_has_role(session_user, t.relowner, 'member')
union all
select 'a tabela ' || t.relname || ' está sem RLS'
from tabelas t where not t.relrowsecurity
union all
-- Uma política permissiva a mais abre a tabela, porque elas se somam. Cada tabela tem exatamente uma.
select 'a tabela ' || t.relname || ' tem ' || count(p.oid) || ' políticas permissivas, e não uma'
from tabelas t left join pg_policy p on p.polrelid = t.oid and p.polpermissive
group by t.relname having count(p.oid) <> 1
union all
-- E ela precisa ser, letra por letra, a comparação com o usuário assinado, para ler e para gravar.
select 'a política ' || p.polname || ' da tabela ' || t.relname || ' não limita as linhas ao usuário'
from tabelas t join pg_policy p on p.polrelid = t.oid and p.polpermissive
where p.polcmd <> '*' or p.polroles <> array[(select oid from pg_roles where rolname = 'pos_user')]
  or pg_get_expr(p.polqual, p.polrelid) is distinct from '(user_id = ( SELECT pos.current_user_id() AS current_user_id))'
  or pg_get_expr(p.polwithcheck, p.polrelid) is distinct from '(user_id = ( SELECT pos.current_user_id() AS current_user_id))'
union all
select 'o papel ' || case when a.grantee = 0 then 'público' else a.grantee::regrole::text end || ' tem acesso à tabela ' || t.relname
from tabelas t cross join aclexplode(t.relacl) a
where a.grantee not in (t.relowner, (select oid from pg_roles where rolname = 'pos_user'))
group by a.grantee, t.relname
union all
select 'o papel ' || case when a.grantee = 0 then 'público' else a.grantee::regrole::text end || ' tem acesso ao esquema pos'
from pg_namespace n cross join aclexplode(n.nspacl) a
where n.nspname = 'pos' and a.grantee not in (n.nspowner, (select oid from pg_roles where rolname = 'pos_user'))
group by a.grantee
union all
select 'o papel ' || r.rolname || ' acessa as chaves em pos_private'
from pg_roles r
where r.rolname in (session_user, 'pos_user')
  and exists (select 1 from pg_namespace where nspname = 'pos_private')
  and has_schema_privilege(r.rolname, 'pos_private', 'usage')
union all
select 'o esquema pos não existe ou está vazio' where not exists (select 1 from tabelas);
