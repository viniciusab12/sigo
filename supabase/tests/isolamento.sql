-- Testes de isolamento entre usuários, em todas as tabelas de pos. Tudo é desfeito no final.
-- Precisa de um papel que possa assumir pos_user, como o superusuário local.
begin;

create function pg_temp.confere(teste text, ok boolean) returns void
language plpgsql as $$
begin
  if ok is not true then raise exception 'FALHOU: %', teste; end if;
end $$;

-- Assina o contexto como a API fará. A chave existe só nesta transação.
insert into pos_private.context_keys (secret) values (convert_to('chave-de-teste-com-mais-de-32-bytes!', 'UTF8'));
create function pg_temp.contexto(u text) returns text
language sql as $$
  select case when u = '' then '' else b || '.' || encode(extensions.hmac(b, 'chave-de-teste-com-mais-de-32-bytes!', 'sha256'), 'hex') end
  from (select u || '.' || (extract(epoch from now())::bigint + 60)::text as b) x
$$;

-- Cria um conjunto completo de dados para um usuário. n diferencia os identificadores.
create function pg_temp.dados(u uuid, n text) returns void
language plpgsql as $$
declare
  p text := '00000000-0000-0000-000' || n || '-00000000000';
begin
  insert into auth.users (id) values (u);
  insert into pos.profiles (user_id) values (u);
  insert into pos.goals (id, user_id, title) values ((p || '1')::uuid, u, 'g');
  insert into pos.terms (id, user_id, name, starts_on, ends_on) values ((p || '1')::uuid, u, 't', '2027-03-01', '2027-07-10');
  insert into pos.subjects (id, user_id, term_id, name) values ((p || '1')::uuid, u, (p || '1')::uuid, 's');
  insert into pos.assessments (id, user_id, subject_id, title, due_at, max_points) values ((p || '1')::uuid, u, (p || '1')::uuid, 'a', '2027-04-02', 30);
  insert into pos.absences (user_id, subject_id, occurred_on, class_hours) values (u, (p || '1')::uuid, '2027-03-08', 2);
  insert into pos.tasks (id, user_id, title) values ((p || '1')::uuid, u, 't1'), ((p || '2')::uuid, u, 't2');
  insert into pos.task_dependencies (user_id, task_id, depends_on_id) values (u, (p || '2')::uuid, (p || '1')::uuid);
  insert into pos.planned_blocks (id, user_id, task_id) values ((p || '1')::uuid, u, (p || '1')::uuid);
  insert into pos.events (id, user_id, title, starts_at, ends_at, recurrence, recurrence_until) values ((p || '1')::uuid, u, 'e', '2027-03-01 11:00Z', '2027-03-01 12:00Z', 'daily', '2027-04-01');
  insert into pos.event_exceptions (user_id, event_id, occurrence_date, cancelled) values (u, (p || '1')::uuid, '2027-03-02', true);
  insert into pos.proposals (id, user_id, window_start, window_end) values ((p || '1')::uuid, u, '2027-03-01', '2027-03-08');
  insert into pos.proposal_items (user_id, proposal_id, title, starts_at, ends_at) values (u, (p || '1')::uuid, 'i', '2027-03-02', '2027-03-03');
end $$;
select pg_temp.dados('00000000-0000-0000-0000-00000000000a', '1');
select pg_temp.dados('00000000-0000-0000-0000-00000000000b', '2');

-- Executa o comando como o usuário informado. Devolve as linhas afetadas, -1 se faltar permissão ou -2 em outro erro.
create function pg_temp.como(u text, comando text, dado jsonb default null) returns bigint
language plpgsql as $$
declare
  n bigint;
begin
  perform set_config('pos.context', pg_temp.contexto(u), true);
  set local role pos_user;
  begin
    if dado is null then execute comando; else execute comando using dado; end if;
    get diagnostics n = row_count;
  exception when insufficient_privilege then
    n := -1;
  when others then
    n := -2;
  end;
  reset role;
  perform set_config('pos.context', '', true);
  return n;
end $$;

-- Repete os testes em cada tabela que existir no esquema.
create function pg_temp.testa_tabela(t regclass) returns void
language plpgsql as $$
declare
  a constant text := '00000000-0000-0000-0000-00000000000a';
  b constant text := '00000000-0000-0000-0000-00000000000b';
  col text;
  linha_b jsonb;
  total_b bigint;
  resto bigint;
begin
  execute format('select count(*), (array_agg(to_jsonb(x)))[1] from %s x where user_id = %L', t, b) into total_b, linha_b;
  perform pg_temp.confere(t || ': faltam dados de teste', total_b > 0);

  perform pg_temp.confere(t || ': A lê os próprios registros', pg_temp.como(a, format('select 1 from %s where user_id = %L', t, a)) > 0);
  perform pg_temp.confere(t || ': A lê registros de B', pg_temp.como(a, format('select 1 from %s where user_id = %L', t, b)) = 0);
  perform pg_temp.confere(t || ': A lê algo sem filtro além do que é seu',
    pg_temp.como(a, format('select 1 from %s', t)) = pg_temp.como(a, format('select 1 from %s where user_id = %L', t, a)));
  perform pg_temp.confere(t || ': leitura sem usuário informado', pg_temp.como('', format('select 1 from %s', t)) = 0);

  -- Primeira coluna que o papel pode alterar.
  select attname into col from pg_attribute
  where attrelid = t and attnum > 0 and not attisdropped and has_column_privilege('pos_user', t, attnum, 'update')
  order by attnum limit 1;
  perform pg_temp.confere(t || ': A altera registro de B', pg_temp.como(a, format('update %s set %I = %I where user_id = %L', t, col, col, b)) = 0);
  perform pg_temp.confere(t || ': A transfere registro para B', pg_temp.como(a, format('update %s set user_id = %L', t, b)) = -1);
  perform pg_temp.confere(t || ': A exclui registro de B', pg_temp.como(a, format('delete from %s where user_id = %L', t, b)) in (0, -1));
  perform pg_temp.confere(t || ': A cria registro em nome de B',
    pg_temp.como(a, format('insert into %s select * from jsonb_populate_record(null::%s, $1)', t, t), linha_b) = -1);
  perform pg_temp.confere(t || ': criação sem usuário informado',
    pg_temp.como('', format('insert into %s select * from jsonb_populate_record(null::%s, $1)', t, t), linha_b) = -1);

  execute format('select count(*) from %s where user_id = %L', t, b) into resto;
  perform pg_temp.confere(t || ': dados de B intactos', resto = total_b);
end $$;
select pg_temp.testa_tabela(c.oid::regclass) from pg_class c
where c.relnamespace = 'pos'::regnamespace and c.relkind in ('r', 'p') order by c.relname;

-- Propostas: só a decisão pode mudar
select pg_temp.confere('mudar horário de item', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'update pos.proposal_items set starts_at = now()') = -1);
select pg_temp.confere('mudar título de item', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'update pos.proposal_items set title = ''x''') = -1);
select pg_temp.confere('excluir item', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.proposal_items') = -1);
select pg_temp.confere('excluir proposta', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.proposals') = -1);
select pg_temp.confere('mudar período da proposta', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'update pos.proposals set window_end = window_end + interval ''1 day''') = -1);
select pg_temp.confere('aceitar item', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'update pos.proposal_items set accepted = true') = 1);
select pg_temp.confere('executar proposta', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'update pos.proposals set status = ''executed'', resolved_at = now()') = 1);

-- Tarefas, avaliações e disciplinas: só exclusão lógica
select pg_temp.confere('apagar tarefa', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.tasks') = -1);
select pg_temp.confere('apagar avaliação', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.assessments') = -1);
select pg_temp.confere('apagar disciplina', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.subjects') = -1);
select pg_temp.confere('apagar objetivo', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.goals') = -1);

-- Histórico: só dá para apagar bloco que ainda não começou
insert into pos.planned_blocks (id, user_id, task_id) values
  ('00000000-0000-0000-0009-000000000001', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0001-000000000001'),
  ('00000000-0000-0000-0009-000000000002', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0001-000000000001');
insert into pos.events (user_id, title, starts_at, ends_at, block_id) values
  ('00000000-0000-0000-0000-00000000000a', 'passado', now() - interval '2 days', now() - interval '47 hours', '00000000-0000-0000-0009-000000000001'),
  ('00000000-0000-0000-0000-00000000000a', 'futuro', now() + interval '2 days', now() + interval '49 hours', '00000000-0000-0000-0009-000000000002');
select pg_temp.confere('apagar bloco realizado', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.planned_blocks where id = ''00000000-0000-0000-0009-000000000001''') = 0);
select pg_temp.confere('apagar evento de bloco realizado', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.events where title = ''passado''') = 0);
select pg_temp.confere('apagar bloco futuro', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'delete from pos.planned_blocks where id = ''00000000-0000-0000-0009-000000000002''') = 1);
select pg_temp.confere('o evento do bloco futuro sai junto', not exists (select 1 from pos.events where title = 'futuro'));
select pg_temp.confere('marcar bloco como perdido', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'update pos.planned_blocks set missed_at = now() where id = ''00000000-0000-0000-0009-000000000001''') = 1);

select pg_temp.confere('dono exclui as tarefas', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'update pos.tasks set deleted_at = now()') = 2);
select pg_temp.confere('a exclusão remove dependências só do dono', not exists (select 1 from pos.task_dependencies where user_id = '00000000-0000-0000-0000-00000000000a') and exists (select 1 from pos.task_dependencies where user_id = '00000000-0000-0000-0000-00000000000b'));
select pg_temp.confere('dono exclui a disciplina', pg_temp.como('00000000-0000-0000-0000-00000000000a', 'update pos.subjects set deleted_at = now()') = 1);
select pg_temp.confere('a avaliação dela foi marcada, e a de B não', (select bool_and((deleted_at is not null) = (user_id = '00000000-0000-0000-0000-00000000000a')) from pos.assessments where user_id in ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b')));

-- Papéis
select pg_temp.confere('pos_api com atributos seguros', (select rolcanlogin and not (rolsuper or rolbypassrls or rolinherit or rolcreatedb or rolcreaterole) from pg_roles where rolname = 'pos_api'));
select pg_temp.confere('pos_user com atributos seguros', (select not (rolcanlogin or rolsuper or rolbypassrls or rolcreatedb or rolcreaterole) from pg_roles where rolname = 'pos_user'));
select pg_temp.confere('papéis do Supabase não acessam pos', not has_schema_privilege('anon', 'pos', 'usage') and not has_schema_privilege('authenticated', 'pos', 'usage'));
select pg_temp.confere('uma política por tabela, só para pos_user', (
  select count(*) filter (where permissive = 'PERMISSIVE') = (select count(*) from pg_class where relnamespace = 'pos'::regnamespace and relkind in ('r', 'p')) and bool_and(roles = '{pos_user}')
  from pg_policies where schemaname = 'pos'));

select 'Todos os testes de isolamento passaram' as resultado;
rollback;
