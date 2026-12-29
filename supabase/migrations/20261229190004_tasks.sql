create table pos.tasks (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  title            text not null,
  notes            text,
  subject_id       uuid,
  goal_id          uuid,
  duration_minutes integer,
  due_at           timestamptz,
  importance       smallint not null default 3,
  difficulty       smallint not null default 3,
  completed_at     timestamptz,
  deleted_at       timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),

  constraint tasks_title_filled check (btrim(title) <> ''),
  constraint tasks_duration_positive check (duration_minutes > 0),
  constraint tasks_importance_range check (importance between 1 and 5),
  constraint tasks_difficulty_range check (difficulty between 1 and 5),
  constraint tasks_owner_key unique (user_id, id),
  -- A lista entre parênteses esvazia só a ligação e preserva o user_id.
  constraint tasks_subject_fk foreign key (user_id, subject_id)
    references pos.subjects (user_id, id) on delete set null (subject_id),
  constraint tasks_goal_fk foreign key (user_id, goal_id)
    references pos.goals (user_id, id) on delete set null (goal_id)
);

-- O banco impede a autorreferência. Ciclos com duas ou mais tarefas são conferidos pela API,
-- com a linha do perfil travada. O procedimento está em docs/dependencias.md.
create table pos.task_dependencies (
  user_id       uuid not null references auth.users (id) on delete cascade,
  task_id       uuid not null,
  depends_on_id uuid not null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  primary key (task_id, depends_on_id),
  constraint task_dependencies_not_self check (task_id <> depends_on_id),
  constraint task_dependencies_task_fk foreign key (user_id, task_id)
    references pos.tasks (user_id, id) on delete cascade,
  constraint task_dependencies_depends_on_fk foreign key (user_id, depends_on_id)
    references pos.tasks (user_id, id) on delete cascade
);

create index tasks_pending_due_idx on pos.tasks (user_id, due_at) where completed_at is null and deleted_at is null;
create index tasks_subject_idx on pos.tasks (user_id, subject_id);
create index tasks_goal_idx on pos.tasks (user_id, goal_id);
create index task_dependencies_depends_on_idx on pos.task_dependencies (user_id, depends_on_id);

create trigger set_updated_at before update on pos.tasks
  for each row execute function pos.set_updated_at();
create trigger set_updated_at before update on pos.task_dependencies
  for each row execute function pos.set_updated_at();

alter table pos.tasks enable row level security;
alter table pos.task_dependencies enable row level security;
