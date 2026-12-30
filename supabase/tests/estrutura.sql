-- Testes da estrutura. Tudo é desfeito no final, então nenhum dado permanece.
begin;

-- Executa um comando que deve falhar na restrição indicada.
create function pg_temp.recusa(teste text, comando text, restricao text) returns void
language plpgsql as $$
declare nome text;
begin
  begin
    execute comando;
  exception when others then
    get stacked diagnostics nome = constraint_name;
    if nome = restricao then return; end if;
    raise exception 'FALHOU: % | esperado %, recebido % (%)', teste, restricao, nome, sqlerrm;
  end;
  raise exception 'FALHOU: % | o banco aceitou', teste;
end $$;

create function pg_temp.confere(teste text, ok boolean) returns void
language plpgsql as $$
begin
  if ok is not true then raise exception 'FALHOU: %', teste; end if;
end $$;

-- Dados: A é o usuário ...0a e B é o ...0b.
insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b');
insert into pos.profiles (user_id) values ('00000000-0000-0000-0000-00000000000a');
insert into pos.goals (id, user_id, title) values
  ('00000000-0000-0000-0001-000000000001', '00000000-0000-0000-0000-00000000000a', 'Objetivo');
insert into pos.terms (id, user_id, name, starts_on, ends_on) values
  ('00000000-0000-0000-0002-000000000001', '00000000-0000-0000-0000-00000000000a', '2027/1', '2027-03-01', '2027-07-10');
insert into pos.subjects (id, user_id, term_id, name, total_class_hours) values
  ('00000000-0000-0000-0003-000000000001', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0002-000000000001', 'Disciplina', 60);
insert into pos.assessments (id, user_id, subject_id, title, due_at, max_points) values
  ('00000000-0000-0000-0004-000000000001', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0003-000000000001', 'Prova', '2027-04-02 11:00Z', 30);
insert into pos.absences (user_id, subject_id, occurred_on, class_hours) values
  ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0003-000000000001', '2027-03-08', 2);
insert into pos.tasks (id, user_id, title, subject_id, goal_id) values
  ('00000000-0000-0000-0005-000000000001', '00000000-0000-0000-0000-00000000000a', 'Tarefa 1', '00000000-0000-0000-0003-000000000001', '00000000-0000-0000-0001-000000000001'),
  ('00000000-0000-0000-0005-000000000002', '00000000-0000-0000-0000-00000000000a', 'Tarefa 2', null, null);
insert into pos.task_dependencies (user_id, task_id, depends_on_id) values
  ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0005-000000000002', '00000000-0000-0000-0005-000000000001');
insert into pos.planned_blocks (id, user_id, task_id, assessment_id) values
  ('00000000-0000-0000-0006-000000000001', '00000000-0000-0000-0000-00000000000a', null, '00000000-0000-0000-0004-000000000001'),
  ('00000000-0000-0000-0006-000000000002', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0005-000000000001', null);
insert into pos.events (id, user_id, title, starts_at, ends_at, block_id) values
  ('00000000-0000-0000-0007-000000000001', '00000000-0000-0000-0000-00000000000a', 'Prova', '2027-03-29 22:00Z', '2027-03-30 00:00Z', '00000000-0000-0000-0006-000000000001'),
  ('00000000-0000-0000-0007-000000000002', '00000000-0000-0000-0000-00000000000a', 'Tarefa 1', '2027-03-30 22:00Z', '2027-03-31 00:00Z', '00000000-0000-0000-0006-000000000002');
insert into pos.events (id, user_id, title, starts_at, ends_at, recurrence, recurrence_days, recurrence_until, subject_id) values
  ('00000000-0000-0000-0007-000000000003', '00000000-0000-0000-0000-00000000000a', 'Aula', '2027-03-01 11:00Z', '2027-03-01 13:00Z', 'weekly', '{1,3}', '2027-07-10', '00000000-0000-0000-0003-000000000001');
insert into pos.events (id, user_id, title, starts_at, ends_at) values
  ('00000000-0000-0000-0007-000000000004', '00000000-0000-0000-0000-00000000000a', 'Consulta', '2027-03-02 11:00Z', '2027-03-02 12:00Z');
insert into pos.event_exceptions (user_id, event_id, occurrence_date, cancelled) values
  ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0007-000000000003', '2027-03-10', true);
insert into pos.proposals (id, user_id, window_start, window_end) values
  ('00000000-0000-0000-0008-000000000001', '00000000-0000-0000-0000-00000000000a', '2027-03-29 11:00Z', '2027-04-05 11:00Z');
insert into pos.proposal_items (id, user_id, proposal_id, title, assessment_id, block_id, starts_at, ends_at) values
  ('00000000-0000-0000-0009-000000000001', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0008-000000000001', 'Prova', '00000000-0000-0000-0004-000000000001', '00000000-0000-0000-0006-000000000001', '2027-03-29 22:00Z', '2027-03-30 00:00Z');
insert into pos.proposal_items (id, user_id, proposal_id, title, task_id, unplaced_minutes, unplaced_reason) values
  ('00000000-0000-0000-0009-000000000002', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0008-000000000001', 'Tarefa 1', '00000000-0000-0000-0005-000000000001', 15, 'no_time_before_due');

-- Valores inválidos
select pg_temp.recusa('pesos somando 95', 'update pos.profiles set weight_delay = 5', 'profiles_weights_sum');
select pg_temp.recusa('peso negativo', 'update pos.profiles set weight_delay = -10, weight_goal = 40', 'profiles_weights_not_negative');
select pg_temp.recusa('bloco máximo menor que o mínimo', 'update pos.profiles set block_max_minutes = 20', 'profiles_block_sizes');
select pg_temp.recusa('fuso inexistente', 'update pos.profiles set timezone = ''Foo/Bar''', 'profiles_timezone_valid');
select pg_temp.recusa('abreviação de fuso', 'update pos.profiles set timezone = ''BRT''', 'profiles_timezone_valid');
select pg_temp.recusa('fuso em formato POSIX', 'update pos.profiles set timezone = ''Foo/Bar5''', 'profiles_timezone_valid');
select pg_temp.recusa('fuso com letras trocadas', 'update pos.events set timezone = ''america/sao_paulo''', 'events_timezone_valid');
select pg_temp.recusa('título só com espaços', 'update pos.tasks set title = ''   ''', 'tasks_title_filled');
select pg_temp.recusa('duração zero', 'update pos.tasks set duration_minutes = 0', 'tasks_duration_positive');
select pg_temp.recusa('importância 6', 'update pos.tasks set importance = 6', 'tasks_importance_range');
select pg_temp.recusa('semestre invertido', 'update pos.terms set ends_on = ''2027-01-01''', 'terms_period');
select pg_temp.recusa('nota acima do valor', 'update pos.assessments set score = 30.5', 'assessments_score_range');
select pg_temp.recusa('tipo de avaliação inexistente', 'update pos.assessments set kind = ''quiz''', 'assessments_kind_valid');
select pg_temp.recusa('falta sem horas', 'update pos.absences set class_hours = 0', 'absences_class_hours_positive');
select pg_temp.recusa('tarefa depende de si mesma', 'update pos.task_dependencies set depends_on_id = task_id', 'task_dependencies_not_self');
select pg_temp.recusa('bloco sem atividade', 'insert into pos.planned_blocks (user_id) values (''00000000-0000-0000-0000-00000000000a'')', 'planned_blocks_one_activity');
select pg_temp.recusa('bloco com duas atividades', 'insert into pos.planned_blocks (user_id, task_id, assessment_id) values (''00000000-0000-0000-0000-00000000000a'', ''00000000-0000-0000-0005-000000000001'', ''00000000-0000-0000-0004-000000000001'')', 'planned_blocks_one_activity');
select pg_temp.recusa('esvaziar a atividade de um bloco', 'update pos.planned_blocks set task_id = null, assessment_id = null', 'planned_blocks_activity_fixed');
select pg_temp.recusa('evento com fim igual ao início', 'update pos.events set ends_at = starts_at', 'events_period');
select pg_temp.recusa('semanal sem dias', 'update pos.events set recurrence_days = null where recurrence = ''weekly''', 'events_days_when_weekly');
select pg_temp.recusa('lista de dias vazia', 'update pos.events set recurrence_days = ''{}'' where recurrence = ''weekly''', 'events_days_valid');
select pg_temp.recusa('dia 8', 'update pos.events set recurrence_days = ''{8}'' where recurrence = ''weekly''', 'events_days_valid');
select pg_temp.recusa('dia nulo na lista', 'update pos.events set recurrence_days = ''{1,null}'' where recurrence = ''weekly''', 'events_days_valid');
select pg_temp.recusa('repetição sem data final', 'update pos.events set recurrence_until = null where recurrence = ''weekly''', 'events_until_when_repeated');
select pg_temp.recusa('bloco repetido', 'update pos.events set recurrence = ''daily'', recurrence_until = ''2027-05-01'' where block_id is not null', 'events_block_not_repeated');
select pg_temp.recusa('evento com duas origens', 'update pos.events set subject_id = ''00000000-0000-0000-0003-000000000001'' where block_id is not null', 'events_one_origin');
select pg_temp.recusa('exceção movida sem horário', 'update pos.event_exceptions set cancelled = false', 'event_exceptions_content');
select pg_temp.recusa('exceção repetida no mesmo dia', 'insert into pos.event_exceptions (user_id, event_id, occurrence_date, cancelled) select user_id, event_id, occurrence_date, true from pos.event_exceptions', 'event_exceptions_once_per_day');
select pg_temp.recusa('proposta encerrada sem data', 'update pos.proposals set status = ''executed''', 'proposals_resolved_when_closed');
select pg_temp.recusa('segunda proposta pendente', 'insert into pos.proposals (user_id, window_start, window_end) select user_id, window_start, window_end from pos.proposals', 'proposals_one_pending_idx');
select pg_temp.recusa('avaliações somando mais de 100 pontos', 'insert into pos.assessments (user_id, subject_id, title, due_at, max_points) values (''00000000-0000-0000-0000-00000000000a'', ''00000000-0000-0000-0003-000000000001'', ''x'', now(), 71)', 'assessments_total_limit');
select pg_temp.recusa('fatores sem todas as chaves', 'update pos.proposal_items set score = 10, factors = ''{"urgency": 10}''', 'proposal_items_factors_valid');
select pg_temp.recusa('fator em texto', 'update pos.proposal_items set score = 10, factors = ''{"urgency": "10", "importance": 0, "goal": 0, "effort": 0, "delay": 0}''', 'proposal_items_factors_valid');
select pg_temp.recusa('fator desconhecido', 'update pos.proposal_items set score = 10, factors = ''{"urgency": 10, "importance": 0, "goal": 0, "effort": 0, "delay": 0, "x": 1}''', 'proposal_items_factors_valid');
select pg_temp.recusa('fatores que não somam a pontuação', 'update pos.proposal_items set score = 50, factors = ''{"urgency": 10, "importance": 0, "goal": 0, "effort": 0, "delay": 0}''', 'proposal_items_factors_valid');
select pg_temp.recusa('fatores sem pontuação', 'update pos.proposal_items set score = null, factors = ''{"urgency": 0, "importance": 0, "goal": 0, "effort": 0, "delay": 0}''', 'proposal_items_factors_valid');
select pg_temp.recusa('item com horário e motivo', 'update pos.proposal_items set unplaced_reason = ''no_free_slot'' where starts_at is not null', 'proposal_items_placed_or_not');
select pg_temp.recusa('aceitar item que não coube', 'update pos.proposal_items set accepted = true where starts_at is null', 'proposal_items_placed_or_not');

-- Ligações com registros de outro usuário
select pg_temp.recusa('B usa semestre de A', 'insert into pos.subjects (user_id, term_id, name) values (''00000000-0000-0000-0000-00000000000b'', ''00000000-0000-0000-0002-000000000001'', ''x'')', 'subjects_term_fk');
select pg_temp.recusa('B usa disciplina de A em avaliação', 'insert into pos.assessments (user_id, subject_id, title, due_at, max_points) values (''00000000-0000-0000-0000-00000000000b'', ''00000000-0000-0000-0003-000000000001'', ''x'', now(), 10)', 'assessments_subject_fk');
select pg_temp.recusa('B usa disciplina de A em falta', 'insert into pos.absences (user_id, subject_id, occurred_on, class_hours) values (''00000000-0000-0000-0000-00000000000b'', ''00000000-0000-0000-0003-000000000001'', ''2027-03-08'', 1)', 'absences_subject_fk');
select pg_temp.recusa('B usa disciplina de A em tarefa', 'insert into pos.tasks (user_id, title, subject_id) values (''00000000-0000-0000-0000-00000000000b'', ''x'', ''00000000-0000-0000-0003-000000000001'')', 'tasks_subject_fk');
select pg_temp.recusa('B usa objetivo de A', 'insert into pos.tasks (user_id, title, goal_id) values (''00000000-0000-0000-0000-00000000000b'', ''x'', ''00000000-0000-0000-0001-000000000001'')', 'tasks_goal_fk');
select pg_temp.recusa('B usa tarefa de A em bloco', 'insert into pos.planned_blocks (user_id, task_id) values (''00000000-0000-0000-0000-00000000000b'', ''00000000-0000-0000-0005-000000000001'')', 'planned_blocks_task_fk');
select pg_temp.recusa('B usa avaliação de A em bloco', 'insert into pos.planned_blocks (user_id, assessment_id) values (''00000000-0000-0000-0000-00000000000b'', ''00000000-0000-0000-0004-000000000001'')', 'planned_blocks_assessment_fk');
select pg_temp.recusa('B usa disciplina de A em evento', 'insert into pos.events (user_id, title, starts_at, ends_at, subject_id) values (''00000000-0000-0000-0000-00000000000b'', ''x'', now(), now() + interval ''1 hour'', ''00000000-0000-0000-0003-000000000001'')', 'events_subject_fk');
select pg_temp.recusa('B usa bloco de A em evento', 'insert into pos.events (user_id, title, starts_at, ends_at, block_id) values (''00000000-0000-0000-0000-00000000000b'', ''x'', now(), now() + interval ''1 hour'', ''00000000-0000-0000-0006-000000000001'')', 'events_block_fk');
select pg_temp.recusa('B cria exceção em evento de A', 'insert into pos.event_exceptions (user_id, event_id, occurrence_date, cancelled) values (''00000000-0000-0000-0000-00000000000b'', ''00000000-0000-0000-0007-000000000003'', ''2027-03-15'', true)', 'event_exceptions_event_fk');
select pg_temp.recusa('B cria item em proposta de A', 'insert into pos.proposal_items (user_id, proposal_id, title, unplaced_reason) values (''00000000-0000-0000-0000-00000000000b'', ''00000000-0000-0000-0008-000000000001'', ''x'', ''no_free_slot'')', 'proposal_items_proposal_fk');

-- Toda chave estrangeira entre tabelas de pos inclui o user_id
select pg_temp.confere('chaves estrangeiras com user_id', not exists (
  select 1 from pg_constraint c
  where c.contype = 'f' and c.connamespace = 'pos'::regnamespace and c.confrelid <> 'auth.users'::regclass
    and not exists (select 1 from pg_attribute a where a.attrelid = c.conrelid and a.attnum = any (c.conkey) and a.attname = 'user_id')));

-- Toda tabela tem RLS ligado e gatilho de atualização
select pg_temp.confere('são 13 tabelas', (select count(*) = 13 from pg_class where relnamespace = 'pos'::regnamespace and relkind = 'r'));
select pg_temp.confere('RLS em todas', not exists (select 1 from pg_class where relnamespace = 'pos'::regnamespace and relkind = 'r' and not relrowsecurity));
select pg_temp.confere('gatilho em todas', not exists (
  select 1 from pg_class c where c.relnamespace = 'pos'::regnamespace and c.relkind = 'r'
    and not exists (select 1 from pg_trigger t where t.tgrelid = c.oid and t.tgname = 'set_updated_at')));

-- updated_at muda sozinho, mesmo que alguém envie outro valor
update pos.goals set title = 'Novo', updated_at = '2000-01-01';
select pg_temp.confere('updated_at automático', (select updated_at = now() from pos.goals));

-- Um evento pode atravessar a meia-noite
insert into pos.events (user_id, title, starts_at, ends_at) values
  ('00000000-0000-0000-0000-00000000000b', 'Viagem', '2027-03-02 23:00Z', '2027-03-04 01:00Z');

-- Outro fuso IANA é aceito em um evento
update pos.events set timezone = 'Europe/Lisbon' where title = 'Consulta';

-- Exclusões. As datas são relativas a hoje, porque a regra separa passado de futuro.
insert into pos.subjects (id, user_id, term_id, name) values
  ('00000000-0000-0000-0003-000000000002', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0002-000000000001', 'Outra');
insert into pos.assessments (id, user_id, subject_id, title, due_at, max_points) values
  ('00000000-0000-0000-0004-000000000002', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0003-000000000002', 'Prova com histórico', now() + interval '9 days', 30);
insert into pos.tasks (id, user_id, title, subject_id) values
  ('00000000-0000-0000-0005-000000000003', '00000000-0000-0000-0000-00000000000a', 'Três horas de estudo', '00000000-0000-0000-0003-000000000002'),
  ('00000000-0000-0000-0005-000000000004', '00000000-0000-0000-0000-00000000000a', 'Depende da anterior', null);
insert into pos.task_dependencies (user_id, task_id, depends_on_id) values
  ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0005-000000000004', '00000000-0000-0000-0005-000000000003');

-- O exemplo da revisão: cinco blocos, três realizados e dois futuros. A prova tem um de cada.
create function pg_temp.bloco(tarefa uuid, prova uuid, dias int, perdido boolean default false) returns void
language plpgsql as $$
declare
  b uuid;
begin
  insert into pos.planned_blocks (user_id, task_id, assessment_id, missed_at)
    values ('00000000-0000-0000-0000-00000000000a', tarefa, prova, case when perdido then now() end) returning id into b;
  insert into pos.events (user_id, title, starts_at, ends_at, block_id)
    values ('00000000-0000-0000-0000-00000000000a', 'bloco', now() + dias * interval '1 day', now() + dias * interval '1 day' + interval '36 minutes', b);
end $$;
select pg_temp.bloco('00000000-0000-0000-0005-000000000003', null, d) from unnest(array[-3, -2, -1, 1, 2]) d;
select pg_temp.bloco(null, '00000000-0000-0000-0004-000000000002', d) from unnest(array[-1, 3]) d;
insert into pos.events (user_id, title, starts_at, ends_at, recurrence, recurrence_days, recurrence_until, subject_id) values
  ('00000000-0000-0000-0000-00000000000a', 'Aula em andamento', now() - interval '20 days', now() - interval '20 days' + interval '1 hour', 'weekly', '{1,2,3,4,5,6,7}', current_date + 60, '00000000-0000-0000-0003-000000000002'),
  ('00000000-0000-0000-0000-00000000000a', 'Aula que ainda não começou', now() + interval '20 days', now() + interval '20 days' + interval '1 hour', 'weekly', '{1}', current_date + 60, '00000000-0000-0000-0003-000000000002');

select pg_temp.recusa('apagar tarefa com blocos', 'delete from pos.tasks where id = ''00000000-0000-0000-0005-000000000003''', 'planned_blocks_task_fk');
select pg_temp.recusa('apagar disciplina com histórico', 'delete from pos.subjects where id = ''00000000-0000-0000-0003-000000000002''', 'planned_blocks_assessment_fk');

update pos.tasks set deleted_at = now() where id = '00000000-0000-0000-0005-000000000003';
select pg_temp.confere('ficam os três blocos realizados', (
  select count(*) = 3 and bool_and(e.starts_at < now()) from pos.planned_blocks b join pos.events e on e.block_id = b.id
  where b.task_id = '00000000-0000-0000-0005-000000000003'));
select pg_temp.confere('nenhum evento de bloco futuro da tarefa sobra', (select count(*) = 1 from pos.events where title = 'bloco' and starts_at > now()));
select pg_temp.confere('dependências da tarefa excluída saem', not exists (select 1 from pos.task_dependencies where depends_on_id = '00000000-0000-0000-0005-000000000003'));
select pg_temp.confere('outras dependências ficam', exists (select 1 from pos.task_dependencies));

update pos.subjects set deleted_at = now() where id = '00000000-0000-0000-0003-000000000002';
select pg_temp.confere('disciplina excluída marca a avaliação', (select deleted_at is not null from pos.assessments where id = '00000000-0000-0000-0004-000000000002'));
select pg_temp.confere('fica só o bloco realizado da prova', (select count(*) = 1 from pos.planned_blocks where assessment_id = '00000000-0000-0000-0004-000000000002'));
select pg_temp.confere('aula em andamento termina', (select recurrence_until between (now() at time zone timezone)::date - 1 and (now() at time zone timezone)::date from pos.events where title = 'Aula em andamento'));
select pg_temp.confere('aula que não começou sai', not exists (select 1 from pos.events where title = 'Aula que ainda não começou'));
select pg_temp.confere('tarefa excluída continua ligada à disciplina', (select subject_id is not null and deleted_at is not null from pos.tasks where id = '00000000-0000-0000-0005-000000000003'));

select pg_temp.recusa('planejar tarefa excluída', 'insert into pos.planned_blocks (user_id, task_id) values (''00000000-0000-0000-0000-00000000000a'', ''00000000-0000-0000-0005-000000000003'')', 'planned_blocks_activity_active');
select pg_temp.recusa('planejar avaliação excluída', 'insert into pos.planned_blocks (user_id, assessment_id) values (''00000000-0000-0000-0000-00000000000a'', ''00000000-0000-0000-0004-000000000002'')', 'planned_blocks_activity_active');
select pg_temp.recusa('depender de tarefa excluída', 'insert into pos.task_dependencies (user_id, task_id, depends_on_id) values (''00000000-0000-0000-0000-00000000000a'', ''00000000-0000-0000-0005-000000000004'', ''00000000-0000-0000-0005-000000000003'')', 'task_dependencies_activity_active');

-- Excluída não conta na soma, mas voltar atrás confere o limite de novo
insert into pos.assessments (user_id, subject_id, title, due_at, max_points) values
  ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0003-000000000002', 'ocupa os 100', now(), 100);
select pg_temp.recusa('desfazer exclusão passando de 100', 'update pos.assessments set deleted_at = null where id = ''00000000-0000-0000-0004-000000000002''', 'assessments_total_limit');

-- Métrica possível depois das exclusões: 3 blocos de 36 minutos, porque um dos 4 anteriores foi marcado como perdido
update pos.planned_blocks set missed_at = now() where id = (
  select b.id from pos.planned_blocks b join pos.events e on e.block_id = b.id
  where b.task_id = '00000000-0000-0000-0005-000000000003' order by e.starts_at limit 1);
select pg_temp.confere('minutos realizados por disciplina', (
  select round(sum(extract(epoch from e.ends_at - e.starts_at)) / 60) = 108
  from pos.planned_blocks b
  join pos.events e on e.block_id = b.id and e.ends_at <= now()
  left join pos.tasks t on t.id = b.task_id
  left join pos.assessments a on a.id = b.assessment_id
  join pos.subjects s on s.id = coalesce(t.subject_id, a.subject_id)
  where b.missed_at is null and s.name = 'Outra'));

delete from pos.goals;
select pg_temp.confere('objetivo excluído não leva tarefa', (select count(*) = 4 and bool_and(goal_id is null) from pos.tasks));

update pos.proposal_items set accepted = false where starts_at is not null;
select pg_temp.recusa('mudar um aceite já dado', 'update pos.proposal_items set accepted = true where starts_at is not null', 'proposal_items_decided_once');
update pos.proposals set status = 'rejected', resolved_at = now();
select pg_temp.recusa('reabrir proposta', 'update pos.proposals set status = ''pending'', resolved_at = null', 'proposals_decided_once');

delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';
select pg_temp.confere('conta leva tudo de A', not exists (select 1 from pos.profiles) and not exists (select 1 from pos.tasks) and not exists (select 1 from pos.proposals) and not exists (select 1 from pos.proposal_items));
select pg_temp.confere('dados de B permanecem', (select count(*) = 1 from pos.events));

select 'Todos os testes de estrutura passaram' as resultado;
rollback;
