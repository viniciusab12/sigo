-- Perfil: uma linha por usuário, com as preferências do motor.
create table pos.profiles (
  user_id            uuid primary key references auth.users (id) on delete cascade,
  timezone           text     not null default 'America/Sao_Paulo',
  sleep_start        time     not null default '23:00',
  sleep_end          time     not null default '07:00',
  daily_limit_minutes smallint not null default 180,
  gap_minutes        smallint not null default 15,
  block_min_minutes  smallint not null default 30,
  block_max_minutes  smallint not null default 120,
  guaranteed_block   boolean  not null default true,
  weight_urgency     smallint not null default 30,
  weight_importance  smallint not null default 25,
  weight_goal        smallint not null default 20,
  weight_effort      smallint not null default 15,
  weight_delay       smallint not null default 10,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),

  constraint profiles_daily_limit_range check (daily_limit_minutes between 0 and 1440),
  constraint profiles_gap_range check (gap_minutes between 0 and 240),
  constraint profiles_block_sizes check (block_min_minutes > 0 and block_max_minutes >= block_min_minutes),
  constraint profiles_weights_not_negative check (
    least(weight_urgency, weight_importance, weight_goal, weight_effort, weight_delay) >= 0
  ),
  constraint profiles_weights_sum check (
    weight_urgency + weight_importance + weight_goal + weight_effort + weight_delay = 100
  )
);

create table pos.goals (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  title      text not null,
  weight     smallint not null default 3,
  closed_at  timestamptz,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint goals_title_filled check (btrim(title) <> ''),
  constraint goals_weight_range check (weight between 1 and 5),
  -- Permite que outras tabelas confiram o dono junto com o identificador.
  constraint goals_owner_key unique (user_id, id)
);

create trigger set_updated_at before update on pos.profiles
  for each row execute function pos.set_updated_at();
create trigger set_updated_at before update on pos.goals
  for each row execute function pos.set_updated_at();

-- Aceita só identificadores IANA exatos, como America/Sao_Paulo. A lista vem do próprio PostgreSQL.
-- A consulta à lista é lenta para repetir em cada evento. Por isso, um evento com o fuso do perfil,
-- que já foi conferido, passa direto.
create function pos.check_timezone() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_table_name <> 'profiles' and exists (
    select 1 from pos.profiles p where p.user_id = new.user_id and p.timezone = new.timezone
  ) then
    return new;
  end if;
  if not exists (select 1 from pg_catalog.pg_timezone_names z where z.name = new.timezone) then
    raise exception 'Fuso horário inválido: %. Use um identificador IANA, como America/Sao_Paulo.', new.timezone
      using errcode = 'check_violation', constraint = tg_table_name || '_timezone_valid';
  end if;
  return new;
end;
$$;
revoke all on function pos.check_timezone() from public;

create trigger check_timezone before insert or update of timezone on pos.profiles
  for each row execute function pos.check_timezone();

-- Sem políticas, o RLS bloqueia todo acesso. As políticas vêm na tarefa 2.4.
alter table pos.profiles enable row level security;
alter table pos.goals enable row level security;
