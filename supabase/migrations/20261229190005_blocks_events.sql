-- Bloco: trabalho planejado pelo motor. O horário fica no evento ligado a ele.
create table pos.planned_blocks (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  task_id       uuid,
  assessment_id uuid,
  pinned        boolean not null default false,
  missed_at     timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  constraint planned_blocks_one_activity check (num_nonnulls(task_id, assessment_id) = 1),
  constraint planned_blocks_owner_key unique (user_id, id),
  -- Sem "on delete": uma atividade que tem blocos não pode ser apagada de verdade, só marcada.
  constraint planned_blocks_task_fk foreign key (user_id, task_id)
    references pos.tasks (user_id, id),
  constraint planned_blocks_assessment_fk foreign key (user_id, assessment_id)
    references pos.assessments (user_id, id)
);

-- Evento: tudo o que ocupa tempo. É aula se tiver subject_id e bloco se tiver block_id.
create table pos.events (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  title            text not null,
  location         text,
  starts_at        timestamptz not null,
  ends_at          timestamptz not null,
  timezone         text not null default 'America/Sao_Paulo',
  recurrence       text not null default 'none',
  recurrence_days  smallint[],
  recurrence_until date,
  reminder_minutes smallint,
  subject_id       uuid,
  block_id         uuid,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),

  constraint events_title_filled check (btrim(title) <> ''),
  constraint events_period check (ends_at > starts_at),
  constraint events_recurrence_valid check (recurrence in ('none', 'daily', 'weekly')),
  constraint events_until_when_repeated check ((recurrence = 'none') = (recurrence_until is null)),
  constraint events_days_when_weekly check ((recurrence = 'weekly') = (recurrence_days is not null)),
  -- 1 é segunda-feira e 7 é domingo.
  constraint events_days_valid check (
    cardinality(recurrence_days) between 1 and 7
    and array_position(recurrence_days, null) is null
    and recurrence_days <@ array[1, 2, 3, 4, 5, 6, 7]::smallint[]
  ),
  constraint events_repeated_length check (
    recurrence = 'none' or ends_at - starts_at <= interval '24 hours'
  ),
  constraint events_reminder_not_negative check (reminder_minutes >= 0),
  constraint events_one_origin check (num_nonnulls(subject_id, block_id) <= 1),
  constraint events_block_not_repeated check (block_id is null or recurrence = 'none'),
  constraint events_owner_key unique (user_id, id),
  constraint events_block_key unique (user_id, block_id),
  constraint events_subject_fk foreign key (user_id, subject_id)
    references pos.subjects (user_id, id) on delete cascade,
  constraint events_block_fk foreign key (user_id, block_id)
    references pos.planned_blocks (user_id, id) on delete cascade
);

-- Exceção: uma ocorrência cancelada ou movida de um evento repetido.
create table pos.event_exceptions (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references auth.users (id) on delete cascade,
  event_id        uuid not null,
  occurrence_date date not null,
  cancelled       boolean not null default false,
  starts_at       timestamptz,
  ends_at         timestamptz,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),

  constraint event_exceptions_content check (
    (cancelled and starts_at is null and ends_at is null)
    or (not cancelled and starts_at is not null and ends_at is not null and ends_at > starts_at)
  ),
  constraint event_exceptions_once_per_day unique (event_id, occurrence_date),
  constraint event_exceptions_event_fk foreign key (user_id, event_id)
    references pos.events (user_id, id) on delete cascade
);

create index planned_blocks_task_idx on pos.planned_blocks (user_id, task_id);
create index planned_blocks_assessment_idx on pos.planned_blocks (user_id, assessment_id);
create index events_single_start_idx on pos.events (user_id, starts_at) where recurrence = 'none';
create index events_repeated_idx on pos.events (user_id) where recurrence <> 'none';
create index events_subject_idx on pos.events (user_id, subject_id);
create index event_exceptions_event_idx on pos.event_exceptions (user_id, event_id);

create trigger set_updated_at before update on pos.planned_blocks
  for each row execute function pos.set_updated_at();
create trigger set_updated_at before update on pos.events
  for each row execute function pos.set_updated_at();
create trigger set_updated_at before update on pos.event_exceptions
  for each row execute function pos.set_updated_at();

create trigger check_timezone before insert or update of timezone on pos.events
  for each row execute function pos.check_timezone();

-- Não se planeja nem se liga uma atividade excluída. O "for share" faz a exclusão e o planejamento
-- simultâneos esperarem um pelo outro.
create function pos.check_activity_active() returns trigger
language plpgsql
set search_path = ''
as $$
declare
  row_data jsonb := to_jsonb(new);
  blocked boolean;
begin
  select bool_or(x.deleted_at is not null) into blocked from (
    select t.deleted_at from pos.tasks t
    where t.user_id = new.user_id
      and t.id in ((row_data ->> 'task_id')::uuid, (row_data ->> 'depends_on_id')::uuid)
    for share
  ) x;
  if blocked is not true and row_data ->> 'assessment_id' is not null then
    select a.deleted_at is not null into blocked from pos.assessments a
    where a.user_id = new.user_id and a.id = (row_data ->> 'assessment_id')::uuid
    for share;
  end if;
  if blocked then
    raise exception 'A atividade foi excluída'
      using errcode = 'check_violation', constraint = tg_table_name || '_activity_active';
  end if;
  return new;
end;
$$;
revoke all on function pos.check_activity_active() from public;
create trigger check_active before insert on pos.planned_blocks
  for each row execute function pos.check_activity_active();
create trigger check_active before insert on pos.task_dependencies
  for each row execute function pos.check_activity_active();

-- Excluir uma tarefa ou avaliação: preenche deleted_at e remove só o que ainda não começou.
create function pos.after_activity_deleted() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  delete from pos.planned_blocks b
  using pos.events e
  where e.block_id = b.id and e.starts_at > now()
    and ((tg_table_name = 'tasks' and b.task_id = new.id)
      or (tg_table_name = 'assessments' and b.assessment_id = new.id));
  if tg_table_name = 'tasks' then
    delete from pos.task_dependencies d where d.task_id = new.id or d.depends_on_id = new.id;
  end if;
  return null;
end;
$$;

-- Excluir uma disciplina: marca as avaliações e encerra as aulas. As aulas passadas ficam.
create function pos.after_subject_deleted() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  update pos.assessments set deleted_at = new.deleted_at where subject_id = new.id and deleted_at is null;
  delete from pos.events where subject_id = new.id and starts_at > now();
  update pos.events
  set recurrence_until = (now() at time zone timezone)::date
    - case when (now() at time zone timezone)::time >= (starts_at at time zone timezone)::time then 0 else 1 end
  where subject_id = new.id and recurrence <> 'none' and recurrence_until >= (now() at time zone timezone)::date;
  return null;
end;
$$;
revoke all on function pos.after_activity_deleted() from public;
revoke all on function pos.after_subject_deleted() from public;

create trigger after_deleted after update of deleted_at on pos.tasks
  for each row when (old.deleted_at is null and new.deleted_at is not null)
  execute function pos.after_activity_deleted();
create trigger after_deleted after update of deleted_at on pos.assessments
  for each row when (old.deleted_at is null and new.deleted_at is not null)
  execute function pos.after_activity_deleted();
create trigger after_deleted after update of deleted_at on pos.subjects
  for each row when (old.deleted_at is null and new.deleted_at is not null)
  execute function pos.after_subject_deleted();

alter table pos.planned_blocks enable row level security;
alter table pos.events enable row level security;
alter table pos.event_exceptions enable row level security;
