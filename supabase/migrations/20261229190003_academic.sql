create table pos.terms (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  name       text not null,
  starts_on  date not null,
  ends_on    date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint terms_name_filled check (btrim(name) <> ''),
  constraint terms_period check (ends_on >= starts_on),
  constraint terms_owner_key unique (user_id, id)
);

-- deleted_at preenchido significa excluída para o usuário. O histórico continua no banco.
create table pos.subjects (
  id                     uuid primary key default gen_random_uuid(),
  user_id                uuid not null references auth.users (id) on delete cascade,
  term_id                uuid not null,
  name                   text not null,
  teacher                text,
  total_class_hours      smallint,
  target_points          smallint not null default 60,
  min_attendance_percent smallint not null default 75,
  max_assessment_points  smallint not null default 50,
  deleted_at             timestamptz,
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now(),

  constraint subjects_name_filled check (btrim(name) <> ''),
  constraint subjects_class_hours_positive check (total_class_hours > 0),
  constraint subjects_target_range check (target_points between 0 and 100),
  constraint subjects_attendance_range check (min_attendance_percent between 0 and 100),
  constraint subjects_max_assessment_range check (max_assessment_points between 1 and 100),
  constraint subjects_owner_key unique (user_id, id),
  constraint subjects_term_fk foreign key (user_id, term_id)
    references pos.terms (user_id, id) on delete cascade
);

create table pos.assessments (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  subject_id    uuid not null,
  title         text not null,
  kind          text not null default 'exam',
  due_at        timestamptz not null,
  max_points    smallint not null,
  score         numeric(5, 2),
  study_minutes integer,
  deleted_at    timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  constraint assessments_title_filled check (btrim(title) <> ''),
  constraint assessments_kind_valid check (kind in ('exam', 'assignment', 'report', 'other')),
  constraint assessments_max_points_range check (max_points between 1 and 100),
  constraint assessments_score_range check (score between 0 and max_points),
  constraint assessments_study_positive check (study_minutes > 0),
  constraint assessments_owner_key unique (user_id, id),
  constraint assessments_subject_fk foreign key (user_id, subject_id)
    references pos.subjects (user_id, id) on delete cascade
);

create table pos.absences (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  subject_id  uuid not null,
  occurred_on date not null,
  class_hours smallint not null,
  note        text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),

  constraint absences_class_hours_positive check (class_hours > 0),
  constraint absences_subject_fk foreign key (user_id, subject_id)
    references pos.subjects (user_id, id) on delete cascade
);

create index subjects_term_idx on pos.subjects (user_id, term_id);
create index assessments_due_idx on pos.assessments (user_id, due_at) where deleted_at is null;
create index assessments_subject_idx on pos.assessments (user_id, subject_id);
create index absences_subject_idx on pos.absences (user_id, subject_id);

create trigger set_updated_at before update on pos.terms
  for each row execute function pos.set_updated_at();
create trigger set_updated_at before update on pos.subjects
  for each row execute function pos.set_updated_at();
create trigger set_updated_at before update on pos.assessments
  for each row execute function pos.set_updated_at();
create trigger set_updated_at before update on pos.absences
  for each row execute function pos.set_updated_at();

-- A soma das avaliações de uma disciplina não passa de 100 pontos.
-- A trava na disciplina impede que dois cadastros simultâneos passem juntos do limite.
create function pos.check_assessment_total() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.deleted_at is not null then
    return new;
  end if;
  perform 1 from pos.subjects s where s.user_id = new.user_id and s.id = new.subject_id for update;
  if new.max_points + coalesce((
    select sum(a.max_points) from pos.assessments a
    where a.user_id = new.user_id and a.subject_id = new.subject_id and a.deleted_at is null and a.id <> new.id
  ), 0) > 100 then
    raise exception 'As avaliações da disciplina passariam de 100 pontos'
      using errcode = 'check_violation', constraint = 'assessments_total_limit';
  end if;
  return new;
end;
$$;
revoke all on function pos.check_assessment_total() from public;
create trigger check_total before insert or update of max_points, subject_id, deleted_at on pos.assessments
  for each row execute function pos.check_assessment_total();

alter table pos.terms enable row level security;
alter table pos.subjects enable row level security;
alter table pos.assessments enable row level security;
alter table pos.absences enable row level security;
