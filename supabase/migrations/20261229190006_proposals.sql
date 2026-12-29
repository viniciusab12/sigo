create table pos.proposals (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  status       text not null default 'pending',
  window_start timestamptz not null,
  window_end   timestamptz not null,
  resolved_at  timestamptz,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),

  constraint proposals_status_valid check (
    status in ('pending', 'executed', 'rejected', 'replaced', 'expired')
  ),
  constraint proposals_window check (window_end > window_start),
  constraint proposals_resolved_when_closed check ((status = 'pending') = (resolved_at is null)),
  constraint proposals_owner_key unique (user_id, id)
);

-- Item: um horário sugerido ou o que não coube. Guarda uma cópia do título para o histórico.
create table pos.proposal_items (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid not null references auth.users (id) on delete cascade,
  proposal_id        uuid not null,
  title              text not null,
  task_id            uuid,
  assessment_id      uuid,
  block_id           uuid,
  starts_at          timestamptz,
  ends_at            timestamptz,
  previous_starts_at timestamptz,
  unplaced_minutes   integer,
  unplaced_reason    text,
  accepted           boolean,
  score              numeric(5, 2),
  factors            jsonb,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),

  constraint proposal_items_title_filled check (btrim(title) <> ''),
  constraint proposal_items_one_activity check (num_nonnulls(task_id, assessment_id) <= 1),
  constraint proposal_items_reason_valid check (
    unplaced_reason in ('no_time_before_due', 'no_free_slot', 'dependency_pending', 'missing_duration')
  ),
  constraint proposal_items_unplaced_positive check (unplaced_minutes > 0),
  constraint proposal_items_placed_or_not check (
    (starts_at is not null and ends_at is not null and ends_at > starts_at
      and unplaced_reason is null and unplaced_minutes is null)
    or (starts_at is null and ends_at is null and previous_starts_at is null
      and accepted is null and unplaced_reason is not null)
  ),
  constraint proposal_items_score_range check (score between 0 and 100),
  -- A justificativa tem os cinco fatores, só eles, em número, e a soma confere com a pontuação.
  constraint proposal_items_factors_valid check (
    case
      when factors is null then true
      when jsonb_typeof(factors) <> 'object' or score is null
        or not factors ?& array['urgency', 'importance', 'goal', 'effort', 'delay']
        or factors - array['urgency', 'importance', 'goal', 'effort', 'delay'] <> '{}'::jsonb
        or jsonb_typeof(factors -> 'urgency') <> 'number' or jsonb_typeof(factors -> 'importance') <> 'number'
        or jsonb_typeof(factors -> 'goal') <> 'number' or jsonb_typeof(factors -> 'effort') <> 'number'
        or jsonb_typeof(factors -> 'delay') <> 'number' then false
      else abs((factors ->> 'urgency')::numeric + (factors ->> 'importance')::numeric + (factors ->> 'goal')::numeric
        + (factors ->> 'effort')::numeric + (factors ->> 'delay')::numeric - score) <= 0.05
    end
  ),
  constraint proposal_items_proposal_fk foreign key (user_id, proposal_id)
    references pos.proposals (user_id, id) on delete cascade,
  constraint proposal_items_task_fk foreign key (user_id, task_id)
    references pos.tasks (user_id, id) on delete set null (task_id),
  constraint proposal_items_assessment_fk foreign key (user_id, assessment_id)
    references pos.assessments (user_id, id) on delete set null (assessment_id),
  constraint proposal_items_block_fk foreign key (user_id, block_id)
    references pos.planned_blocks (user_id, id) on delete set null (block_id)
);

-- No máximo uma proposta pendente por usuário.
create unique index proposals_one_pending_idx on pos.proposals (user_id) where status = 'pending';
create index proposals_history_idx on pos.proposals (user_id, created_at desc);
create index proposal_items_proposal_idx on pos.proposal_items (user_id, proposal_id);
create index proposal_items_task_idx on pos.proposal_items (user_id, task_id);
create index proposal_items_assessment_idx on pos.proposal_items (user_id, assessment_id);
create index proposal_items_block_idx on pos.proposal_items (user_id, block_id);

create trigger set_updated_at before update on pos.proposals
  for each row execute function pos.set_updated_at();
create trigger set_updated_at before update on pos.proposal_items
  for each row execute function pos.set_updated_at();

-- Uma decisão tomada não muda: proposta encerrada não reabre e o aceite de um item é dado uma vez.
create function pos.refuse_decided_change() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'A proposta já foi decidida'
    using errcode = 'check_violation', constraint = tg_table_name || '_decided_once';
end;
$$;
revoke all on function pos.refuse_decided_change() from public;
create trigger decided_once before update of status, resolved_at on pos.proposals
  for each row when (old.status <> 'pending') execute function pos.refuse_decided_change();
create trigger decided_once before update of accepted on pos.proposal_items
  for each row when (old.accepted is not null and new.accepted is distinct from old.accepted)
  execute function pos.refuse_decided_change();

alter table pos.proposals enable row level security;
alter table pos.proposal_items enable row level security;
