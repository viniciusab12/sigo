-- Vinte usuários e cerca de 21 mil linhas, para testar isolamento e cópia com volume.
-- Só para o banco temporário de executar.sh. Os dados ficam, e a cópia de segurança é testada com eles.
create temp table novos as select gen_random_uuid() as id, g from generate_series(1, 20) g;

insert into auth.users (id, email) select id, 'pessoa' || g || '@example.com' from novos;
insert into pos.profiles (user_id) select id from novos;
insert into pos.goals (user_id, title, closed_at) select id, 'Objetivo ' || n, case when n = 3 then now() end from novos, generate_series(1, 5) n;
insert into pos.terms (user_id, name, starts_on, ends_on) select id, 'Semestre', '2027-03-01', '2027-07-01' from novos;
insert into pos.subjects (user_id, term_id, name)
  select t.user_id, t.id, 'Disciplina ' || n from pos.terms t join novos on novos.id = t.user_id, generate_series(1, 5) n;
insert into pos.assessments (user_id, subject_id, title, due_at, max_points)
  select s.user_id, s.id, 'Prova ' || n, now() + n * interval '9 days', 25 from pos.subjects s join novos on novos.id = s.user_id, generate_series(1, 4) n;
insert into pos.absences (user_id, subject_id, occurred_on, class_hours)
  select s.user_id, s.id, '2027-03-08', 2 from pos.subjects s join novos on novos.id = s.user_id;
insert into pos.tasks (user_id, title, notes, duration_minutes, completed_at)
  select id, 'Tarefa ' || n || ' ção 🙂', repeat('nota ', 20), 30 + n, case when n % 4 = 0 then now() end from novos, generate_series(1, 500) n;

create temp table ordem as
  select t.user_id, t.id, row_number() over dono as n, lag(t.id) over dono as anterior
  from pos.tasks t join novos on novos.id = t.user_id window dono as (partition by t.user_id order by t.id);
insert into pos.task_dependencies (user_id, task_id, depends_on_id) select user_id, id, anterior from ordem where n % 3 = 0;
insert into pos.planned_blocks (user_id, task_id, missed_at) select user_id, id, case when n % 10 = 0 then now() end from ordem where n <= 200;
insert into pos.events (user_id, title, starts_at, ends_at, block_id)
  select b.user_id, 'Bloco', d.dia, d.dia + interval '1 hour', b.id
  from (select *, row_number() over (order by id) n from pos.planned_blocks) b join novos on novos.id = b.user_id,
  lateral (select now() + (b.n % 60 - 30) * interval '1 day') d (dia);
insert into pos.events (user_id, title, starts_at, ends_at, recurrence, recurrence_days, recurrence_until, subject_id)
  select s.user_id, 'Aula', '2027-03-01 11:00Z', '2027-03-01 13:00Z', 'weekly', '{1,3}', '2027-07-01', s.id
  from pos.subjects s join novos on novos.id = s.user_id;
insert into pos.event_exceptions (user_id, event_id, occurrence_date, cancelled)
  select e.user_id, e.id, '2027-03-08', true from pos.events e join novos on novos.id = e.user_id where e.recurrence = 'weekly';
insert into pos.proposals (user_id, status, resolved_at, window_start, window_end)
  select id, (array['executed', 'rejected', 'replaced', 'expired'])[1 + n % 4], now(), now(), now() + interval '7 days' from novos, generate_series(1, 8) n;
insert into pos.proposals (user_id, window_start, window_end) select id, now(), now() + interval '7 days' from novos;
insert into pos.proposal_items (user_id, proposal_id, title, starts_at, ends_at)
  select p.user_id, p.id, 'Item', now(), now() + interval '1 hour'
  from pos.proposals p join novos on novos.id = p.user_id, generate_series(1, 6) where p.status = 'pending';
update pos.tasks t set deleted_at = now() from novos where novos.id = t.user_id and t.title like 'Tarefa 1%';

-- Cada pessoa, em cada tabela, vê exatamente as próprias linhas: nem uma a mais, nem uma a menos.
begin;
insert into pos_private.context_keys (secret) values (convert_to('chave-de-teste-com-mais-de-32-bytes!', 'UTF8'));
do $$
declare
  pessoa uuid; tabela text; base text; minhas bigint; vistas bigint; alheias bigint; conferidas int := 0;
begin
  for tabela in select tablename from pg_tables where schemaname = 'pos' loop
    for pessoa in select id from novos loop
      execute format('select count(*) from pos.%I where user_id = $1', tabela) into minhas using pessoa;
      base := pessoa || '.' || (extract(epoch from now())::bigint + 60);
      perform set_config('pos.context',
        base || '.' || encode(extensions.hmac(base, 'chave-de-teste-com-mais-de-32-bytes!', 'sha256'), 'hex'), true);
      set local role pos_user;
      execute format('select count(*), count(*) filter (where user_id <> $1) from pos.%I', tabela) into vistas, alheias using pessoa;
      reset role;
      if minhas = 0 or vistas <> minhas or alheias <> 0 then
        raise exception 'FALHOU: em %, a pessoa tem % linhas, viu % e % eram de outra', tabela, minhas, vistas, alheias;
      end if;
      conferidas := conferidas + 1;
    end loop;
  end loop;
  if conferidas <> 13 * 20 then raise exception 'FALHOU: só % combinações conferidas', conferidas; end if;
end $$;
rollback;
select 'ok  isolamento com volume: ' || count(*) || ' pessoas em 13 tabelas' from novos;
