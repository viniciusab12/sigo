-- Dados fictícios para desenvolvimento. Reproduz a semana de exemplo de docs/motor.md.
-- Recusa-se a rodar se já existir qualquer conta, para nunca se misturar a dados reais.
do $$
declare
  u constant uuid := '00000000-0000-0000-0000-0000000000de';
  tz constant text := 'America/Sao_Paulo';
  -- Segunda-feira da próxima semana. As datas acompanham o dia em que o arquivo é executado.
  seg constant date := date_trunc('week', now() at time zone tz)::date + 7;
  objetivo uuid; semestre uuid; sinais uuid; eletro uuid; prova uuid; relatorio uuid; portfolio uuid; leitura uuid;
  aula uuid; bloco_feito uuid; bloco_perdido uuid; proposta uuid;
begin
  if exists (select 1 from auth.users) then
    raise exception 'Já existem contas neste banco. Os dados fictícios só entram em um banco vazio.';
  end if;

  insert into auth.users (id, email) values (u, 'demo@example.com');
  insert into pos.profiles (user_id) values (u);
  insert into pos.goals (user_id, title, weight) values (u, 'Conseguir estágio', 5) returning id into objetivo;

  insert into pos.terms (user_id, name, starts_on, ends_on) values (u, 'Semestre de exemplo', seg - 42, seg + 84) returning id into semestre;
  insert into pos.subjects (user_id, term_id, name, teacher, total_class_hours) values (u, semestre, 'Sinais e Sistemas', 'Professora Exemplo', 60) returning id into sinais;
  insert into pos.subjects (user_id, term_id, name, total_class_hours) values (u, semestre, 'Eletromagnetismo', 60) returning id into eletro;

  -- 42 pontos obtidos, 40 possíveis: faltam 18 para a meta de 60.
  insert into pos.assessments (user_id, subject_id, title, kind, due_at, max_points, score) values
    (u, sinais, 'Prova 1', 'exam', (seg - 28 + time '08:00') at time zone tz, 30, 22),
    (u, sinais, 'Prova 2', 'exam', (seg - 14 + time '08:00') at time zone tz, 30, 20);
  insert into pos.assessments (user_id, subject_id, title, kind, due_at, max_points, study_minutes)
    values (u, sinais, 'Prova 3', 'exam', (seg + 4 + time '08:00') at time zone tz, 30, 240) returning id into prova;
  insert into pos.assessments (user_id, subject_id, title, kind, due_at, max_points)
    values (u, sinais, 'Listas', 'assignment', (seg + 60 + time '23:59') at time zone tz, 10);
  insert into pos.absences (user_id, subject_id, occurred_on, class_hours, note) values (u, sinais, seg - 7, 2, 'Consulta médica');

  insert into pos.tasks (user_id, title, subject_id, duration_minutes, due_at, importance, difficulty)
    values (u, 'Relatório de laboratório', eletro, 120, (seg + 3 + time '20:00') at time zone tz, 4, 2) returning id into relatorio;
  insert into pos.tasks (user_id, title, goal_id, duration_minutes, importance, difficulty)
    values (u, 'Atualizar portfólio', objetivo, 180, 5, 4) returning id into portfolio;
  insert into pos.tasks (user_id, title, duration_minutes, completed_at)
    values (u, 'Ler roteiro do laboratório', 30, (seg - 12 + time '20:00') at time zone tz) returning id into leitura;
  insert into pos.tasks (user_id, title) values (u, 'Comprar caderno');
  insert into pos.task_dependencies (user_id, task_id, depends_on_id) values (u, relatorio, leitura);

  -- Aulas: segunda e quarta, com uma cancelada; terça e quinta.
  insert into pos.events (user_id, title, location, starts_at, ends_at, timezone, recurrence, recurrence_days, recurrence_until, subject_id)
    values (u, 'Sinais e Sistemas', 'Sala 101', (seg - 42 + time '08:00') at time zone tz, (seg - 42 + time '09:40') at time zone tz, tz, 'weekly', '{1,3}', seg + 84, sinais) returning id into aula;
  insert into pos.events (user_id, title, location, starts_at, ends_at, timezone, recurrence, recurrence_days, recurrence_until, subject_id)
    values (u, 'Eletromagnetismo', 'Sala 202', (seg - 41 + time '10:00') at time zone tz, (seg - 41 + time '11:40') at time zone tz, tz, 'weekly', '{2,4}', seg + 84, eletro);
  insert into pos.event_exceptions (user_id, event_id, occurrence_date, cancelled) values (u, aula, seg + 9, true);
  insert into pos.events (user_id, title, starts_at, ends_at, timezone, reminder_minutes)
    values (u, 'Dentista', (seg + 2 + time '19:00') at time zone tz, (seg + 2 + time '22:00') at time zone tz, tz, 60);

  -- Um bloco realizado e um perdido, sempre antes de hoje.
  insert into pos.planned_blocks (user_id, task_id) values (u, leitura) returning id into bloco_feito;
  insert into pos.planned_blocks (user_id, task_id, missed_at) values (u, relatorio, (seg - 10 + time '21:00') at time zone tz) returning id into bloco_perdido;
  insert into pos.events (user_id, title, starts_at, ends_at, timezone, block_id) values
    (u, 'Ler roteiro do laboratório', (seg - 12 + time '19:30') at time zone tz, (seg - 12 + time '20:00') at time zone tz, tz, bloco_feito),
    (u, 'Relatório de laboratório', (seg - 10 + time '19:00') at time zone tz, (seg - 10 + time '20:00') at time zone tz, tz, bloco_perdido);

  -- Proposta pendente com o resultado calculado em docs/motor.md.
  insert into pos.proposals (user_id, window_start, window_end)
    values (u, (seg + time '08:00') at time zone tz, (seg + 7 + time '08:00') at time zone tz) returning id into proposta;
  insert into pos.proposal_items (user_id, proposal_id, title, task_id, starts_at, ends_at, score, factors) values
    (u, proposta, 'Relatório de laboratório', relatorio, (seg + time '19:00') at time zone tz, (seg + time '21:00') at time zone tz, 50.00,
      '{"urgency": 22.50, "importance": 18.75, "goal": 0, "effort": 3.75, "delay": 5.00}'),
    (u, proposta, 'Atualizar portfólio', portfolio, (seg + 4 + time '14:00') at time zone tz, (seg + 4 + time '16:00') at time zone tz, 53.44,
      '{"urgency": 0, "importance": 25.00, "goal": 20.00, "effort": 8.44, "delay": 0}'),
    (u, proposta, 'Atualizar portfólio', portfolio, (seg + 4 + time '16:15') at time zone tz, (seg + 4 + time '17:15') at time zone tz, 53.44,
      '{"urgency": 0, "importance": 25.00, "goal": 20.00, "effort": 8.44, "delay": 0}');
  insert into pos.proposal_items (user_id, proposal_id, title, assessment_id, starts_at, ends_at, score, factors)
    select u, proposta, 'Prova 3', prova, (seg + d + i) at time zone tz, (seg + d + f) at time zone tz, 52.93,
      '{"urgency": 21.43, "importance": 15.00, "goal": 9.00, "effort": 7.50, "delay": 0}'::jsonb
    from (values (1, time '19:00', time '21:00'), (1, time '21:15', time '22:00'), (3, time '19:00', time '20:00')) as b (d, i, f);
  insert into pos.proposal_items (user_id, proposal_id, title, assessment_id, unplaced_minutes, unplaced_reason)
    values (u, proposta, 'Prova 3', prova, 15, 'no_time_before_due');
end;
$$;
