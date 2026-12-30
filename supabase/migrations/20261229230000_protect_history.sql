-- Fecha os caminhos pelos quais o histórico ainda podia ser reescrito (decisão 025) e limita o tempo
-- que a API pode ocupar o banco. Não altera nenhuma tabela nem dado existente.

-- Os itens de uma proposta só mudam enquanto ela está pendente. Por isso, ao aprovar, a API responde
-- os itens primeiro e muda a situação da proposta por último.
create function pos.check_proposal_pending() returns trigger
language plpgsql
set search_path = ''
as $$
declare
  current_status text;
begin
  -- Quando um bloco futuro é apagado, a chave estrangeira esvazia block_id sozinha. Isso continua valendo.
  if tg_op = 'UPDATE' and new.accepted is not distinct from old.accepted
    and old.block_id is not null and new.block_id is null
    and not exists (select 1 from pos.planned_blocks b where b.user_id = old.user_id and b.id = old.block_id)
  then
    return new;
  end if;
  -- "for share" faz a inclusão de um item e a decisão da proposta esperarem uma pela outra.
  select p.status into current_status from pos.proposals p
  where p.user_id = new.user_id and p.id = new.proposal_id
  for share;
  -- Se a proposta não existe, a chave estrangeira recusa em seguida.
  if current_status <> 'pending' then
    raise exception 'A proposta já foi decidida'
      using errcode = 'check_violation', constraint = 'proposal_items_decided';
  end if;
  return new;
end;
$$;
revoke all on function pos.check_proposal_pending() from public;
create trigger check_pending_insert before insert on pos.proposal_items
  for each row execute function pos.check_proposal_pending();
create trigger check_pending_update before update of accepted, block_id on pos.proposal_items
  for each row when (new.accepted is distinct from old.accepted or new.block_id is distinct from old.block_id)
  execute function pos.check_proposal_pending();

-- Um bloco pertence para sempre à atividade para a qual foi planejado.
create function pos.refuse_block_activity_change() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'A atividade de um bloco não muda'
    using errcode = 'check_violation', constraint = 'planned_blocks_activity_fixed';
end;
$$;
revoke all on function pos.refuse_block_activity_change() from public;
create trigger activity_fixed before update of task_id, assessment_id on pos.planned_blocks
  for each row when (new.task_id is distinct from old.task_id or new.assessment_id is distinct from old.assessment_id)
  execute function pos.refuse_block_activity_change();

-- O evento de um bloco não se separa dele, e o horário não muda depois que o bloco começou.
-- Sem isto, bastava mover um bloco realizado para o futuro e então apagá-lo.
create function pos.check_block_event_change() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.block_id is distinct from old.block_id then
    raise exception 'O evento e o bloco não se separam'
      using errcode = 'check_violation', constraint = 'events_block_fixed';
  end if;
  if old.starts_at <= now() then
    raise exception 'O bloco já começou'
      using errcode = 'check_violation', constraint = 'events_block_started';
  end if;
  return new;
end;
$$;
revoke all on function pos.check_block_event_change() from public;
create trigger block_history before update of starts_at, ends_at, block_id on pos.events
  for each row when (
    new.block_id is distinct from old.block_id
    or (old.block_id is not null and (new.starts_at is distinct from old.starts_at or new.ends_at is distinct from old.ends_at))
  )
  execute function pos.check_block_event_change();

-- Limites de cada conexão da API. Uma consulta presa não pode segurar as poucas conexões do plano gratuito.
alter role pos_api set statement_timeout = '10s';
alter role pos_api set lock_timeout = '5s';
alter role pos_api set idle_in_transaction_session_timeout = '30s';
