-- Papéis. São globais no servidor, por isso a verificação antes de criar.
-- pos_user: papel que cada transação assume. Não entra no banco sozinho.
-- pos_api: papel da conexão da API. A senha é definida à mão, fora do repositório.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'pos_user') then
    create role pos_user nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'pos_api') then
    create role pos_api login noinherit;
  end if;
end;
$$;
grant pos_user to pos_api;

-- Chaves que comprovam quem é o usuário. Nem pos_api nem pos_user conseguem ler este esquema.
-- O valor é inserido à mão em cada ambiente e é igual ao da variável de ambiente da API.
-- Pode haver duas chaves por alguns minutos, durante a troca.
create schema pos_private;
revoke all on schema pos_private from public;
create table pos_private.context_keys (
  id         smallint generated always as identity primary key,
  secret     bytea not null,
  created_at timestamptz not null default now(),
  constraint context_keys_length check (octet_length(secret) >= 32)
);
alter table pos_private.context_keys enable row level security;

create extension if not exists pgcrypto with schema extensions;

-- Devolve o usuário da transação, depois de conferir a assinatura feita pela API.
-- Formato de pos.context: usuário.validade.assinatura, com HMAC-SHA256 em hexadecimal.
-- Sem contexto, devolve nulo e nenhuma linha aparece. Com contexto falso ou vencido, gera erro.
create function pos.current_user_id() returns uuid
language plpgsql stable security definer
-- pg_temp por último impede que objetos temporários tomem o lugar dos verdadeiros.
set search_path = pg_catalog, pg_temp
as $$
declare
  context text := current_setting('pos.context', true);
  parts text[];
begin
  if context is null or context = '' then
    return null;
  end if;
  parts := string_to_array(context, '.');
  if context !~ '^[0-9a-f-]{36}\.[0-9]{1,11}\.[0-9a-f]{64}$'
    or to_timestamp(parts[2]::bigint) not between now() and now() + interval '5 minutes'
    or not exists (
      select 1 from pos_private.context_keys k
      where encode(extensions.hmac(convert_to(parts[1] || '.' || parts[2], 'UTF8'), k.secret, 'sha256'), 'hex') = parts[3]
    )
  then
    raise exception 'Contexto de usuário inválido ou vencido' using errcode = 'insufficient_privilege';
  end if;
  return parts[1]::uuid;
end;
$$;
revoke all on function pos.current_user_id() from public;

-- Privilégios: o que pode ser feito em cada tabela.
grant usage on schema pos to pos_user;
grant execute on function pos.current_user_id() to pos_user;

grant select, insert, update, delete on
  pos.profiles, pos.terms, pos.absences,
  pos.task_dependencies, pos.planned_blocks, pos.events, pos.event_exceptions
to pos_user;

-- Tarefas, avaliações, disciplinas e objetivos não são apagados: a exclusão preenche deleted_at.
grant select, insert, update on pos.tasks, pos.assessments, pos.subjects, pos.goals to pos_user;

-- Uma proposta não é editada nem apagada. Só a decisão do usuário é registrada.
grant select, insert on pos.proposals, pos.proposal_items to pos_user;
grant update (status, resolved_at) on pos.proposals to pos_user;
grant update (accepted, block_id) on pos.proposal_items to pos_user;

-- Políticas: em quais linhas. "using" vale para a linha existente e "with check" para a resultante.
create policy owner_only on pos.profiles for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.goals for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.terms for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.subjects for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.assessments for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.absences for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.tasks for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.task_dependencies for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.planned_blocks for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.events for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.event_exceptions for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.proposals for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));
create policy owner_only on pos.proposal_items for all to pos_user
  using (user_id = (select pos.current_user_id())) with check (user_id = (select pos.current_user_id()));

-- O que já começou é histórico e não pode ser apagado pelo usuário, só marcado como perdido.
-- Políticas restritivas se somam às anteriores: as duas condições precisam ser verdadeiras.
create policy keep_history on pos.planned_blocks as restrictive for delete to pos_user
  using (exists (select 1 from pos.events e where e.block_id = planned_blocks.id and e.starts_at > now()));
create policy keep_history on pos.events as restrictive for delete to pos_user
  using (block_id is null or starts_at > now());
