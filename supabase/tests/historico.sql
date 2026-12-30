-- O histórico não pode ser reescrito, por nenhum caminho. Tudo roda como pos_user e é desfeito no final.
begin;

create function pg_temp.confere(teste text, ok boolean) returns void
language plpgsql as $$
begin
  if ok is not true then raise exception 'FALHOU: %', teste; end if;
end $$;

insert into pos_private.context_keys (secret) values (convert_to('chave-de-teste-com-mais-de-32-bytes!', 'UTF8'));
insert into auth.users (id) values ('00000000-0000-0000-0000-00000000000a');

insert into pos.tasks (id, user_id, title) values
  ('00000000-0000-0000-0001-000000000001', '00000000-0000-0000-0000-00000000000a', 'ativa'),
  ('00000000-0000-0000-0001-000000000002', '00000000-0000-0000-0000-00000000000a', 'outra'),
  ('00000000-0000-0000-0001-000000000003', '00000000-0000-0000-0000-00000000000a', 'excluída');
update pos.tasks set deleted_at = now() where title = 'excluída';

-- Bloco 1 já terminou, 2 está em andamento e 3 ainda não começou.
insert into pos.planned_blocks (id, user_id, task_id) values
  ('00000000-0000-0000-0002-000000000001', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0001-000000000001'),
  ('00000000-0000-0000-0002-000000000002', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0001-000000000001'),
  ('00000000-0000-0000-0002-000000000003', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0001-000000000001');
insert into pos.events (id, user_id, title, starts_at, ends_at, block_id) values
  ('00000000-0000-0000-0003-000000000001', '00000000-0000-0000-0000-00000000000a', 'terminou', now() - interval '26 hours', now() - interval '25 hours', '00000000-0000-0000-0002-000000000001'),
  ('00000000-0000-0000-0003-000000000002', '00000000-0000-0000-0000-00000000000a', 'em andamento', now() - interval '10 minutes', now() + interval '50 minutes', '00000000-0000-0000-0002-000000000002'),
  ('00000000-0000-0000-0003-000000000003', '00000000-0000-0000-0000-00000000000a', 'futuro', now() + interval '1 day', now() + interval '25 hours', '00000000-0000-0000-0002-000000000003');
insert into pos.events (id, user_id, title, starts_at, ends_at) values
  ('00000000-0000-0000-0003-000000000004', '00000000-0000-0000-0000-00000000000a', 'compromisso antigo', now() - interval '3 days', now() - interval '71 hours');

-- Proposta 1 executada, 2 recusada e 3 pendente, cada uma com um item sem resposta.
insert into pos.proposals (id, user_id, window_start, window_end)
select ('00000000-0000-0000-0004-00000000000' || n)::uuid, '00000000-0000-0000-0000-00000000000a', now(), now() + interval '7 days'
from generate_series(1, 1) n;
insert into pos.proposal_items (id, user_id, proposal_id, title, starts_at, ends_at, block_id) values
  ('00000000-0000-0000-0005-000000000001', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0004-000000000001', 'i', now() + interval '1 day', now() + interval '25 hours', '00000000-0000-0000-0002-000000000003');
update pos.proposals set status = 'executed', resolved_at = now() where status = 'pending';
insert into pos.proposals (id, user_id, window_start, window_end) values
  ('00000000-0000-0000-0004-000000000002', '00000000-0000-0000-0000-00000000000a', now(), now() + interval '7 days');
insert into pos.proposal_items (id, user_id, proposal_id, title, starts_at, ends_at) values
  ('00000000-0000-0000-0005-000000000002', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0004-000000000002', 'i', now(), now() + interval '1 hour');
update pos.proposals set status = 'rejected', resolved_at = now() where status = 'pending';
insert into pos.proposals (id, user_id, window_start, window_end) values
  ('00000000-0000-0000-0004-000000000003', '00000000-0000-0000-0000-00000000000a', now(), now() + interval '7 days');
insert into pos.proposal_items (id, user_id, proposal_id, title, starts_at, ends_at) values
  ('00000000-0000-0000-0005-000000000003', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0004-000000000003', 'i', now(), now() + interval '1 hour');

select set_config('pos.context', b || '.' || encode(extensions.hmac(b, 'chave-de-teste-com-mais-de-32-bytes!', 'sha256'), 'hex'), true) is not null as assinado
from (select '00000000-0000-0000-0000-00000000000a.' || (extract(epoch from now())::bigint + 120)::text as b) x;
set local role pos_user;

-- Devolve a regra que recusou, 'aceito' com o número de linhas, ou 'nada' se nenhuma linha foi afetada.
create function pg_temp.tenta(comando text) returns text
language plpgsql as $$
declare
  n bigint;
  regra text;
begin
  begin
    execute comando;
    get diagnostics n = row_count;
    raise exception 'desfaz' using errcode = 'P0099';
  exception
    when sqlstate 'P0099' then return case when n = 0 then 'nada' else 'aceito' end;
    when others then
      get stacked diagnostics regra = constraint_name;
      return coalesce(nullif(regra, ''), sqlstate);
  end;
end $$;
create function pg_temp.recusa(teste text, comando text, regra text) returns void
language plpgsql as $$
declare
  r text := pg_temp.tenta(comando);
begin
  if r is distinct from regra then raise exception 'FALHOU: % | esperado: %, veio: %', teste, regra, r; end if;
end $$;

-- Propostas decididas
select pg_temp.recusa('item novo em proposta ' || p, format(
  'insert into pos.proposal_items (user_id, proposal_id, title, starts_at, ends_at) values (''00000000-0000-0000-0000-00000000000a'', ''00000000-0000-0000-0004-00000000000%s'', ''x'', now(), now() + interval ''1 hour'')', n), 'proposal_items_decided')
from (values (1, 'executada'), (2, 'recusada')) v(n, p);
select pg_temp.recusa('responder item de proposta já decidida, com ' || a, format('update pos.proposal_items set accepted = %s where proposal_id = ''00000000-0000-0000-0004-00000000000%s''', a, n), 'proposal_items_decided')
from (values (1), (2)) v(n), (values ('true'), ('false')) w(a);
select pg_temp.recusa('trocar o bloco de um item decidido', 'update pos.proposal_items set block_id = ''00000000-0000-0000-0002-000000000001'' where id = ''00000000-0000-0000-0005-000000000001''', 'proposal_items_decided');
select pg_temp.recusa('soltar o bloco de um item decidido', 'update pos.proposal_items set block_id = null where id = ''00000000-0000-0000-0005-000000000001''', 'proposal_items_decided');

-- Blocos
select pg_temp.recusa('bloco muda para tarefa excluída', 'update pos.planned_blocks set task_id = ''00000000-0000-0000-0001-000000000003''', 'planned_blocks_activity_fixed');
select pg_temp.recusa('bloco muda para outra tarefa', 'update pos.planned_blocks set task_id = ''00000000-0000-0000-0001-000000000002''', 'planned_blocks_activity_fixed');
select pg_temp.recusa('mover o bloco ' || t || ', campo ' || campo, format('update pos.events set %s where title = %L', campo, t), 'events_block_started')
from (values ('terminou'), ('em andamento')) v(t),
     (values ('starts_at = now() + interval ''1 day'', ends_at = now() + interval ''2 days'''), ('ends_at = now() + interval ''2 days'''), ('starts_at = now() - interval ''30 hours''')) w(campo);
select pg_temp.recusa('soltar o evento do bloco ' || t, format('update pos.events set block_id = null where title = %L', t), 'events_block_fixed')
from (values ('terminou'), ('futuro')) v(t);
select pg_temp.recusa('transformar um compromisso em bloco', 'update pos.events set block_id = ''00000000-0000-0000-0002-000000000001'' where title = ''compromisso antigo''', 'events_block_fixed');
select pg_temp.confere('apagar ' || t || ' não afeta nada', pg_temp.tenta(format('delete from pos.%s', c)) = 'nada')
from (values ('evento realizado', 'events where title in (''terminou'', ''em andamento'')'), ('bloco realizado', 'planned_blocks where id = ''00000000-0000-0000-0002-000000000001''')) v(t, c);

-- O que continua permitido
select pg_temp.confere(t, pg_temp.tenta(c) = 'aceito') from (values
  ('mover bloco que não começou', 'update pos.events set starts_at = now() + interval ''2 days'', ends_at = now() + interval ''49 hours'' where title = ''futuro'''),
  ('marcar bloco realizado como perdido', 'update pos.planned_blocks set missed_at = now() where id = ''00000000-0000-0000-0002-000000000001'''),
  ('fixar bloco', 'update pos.planned_blocks set pinned = true where id = ''00000000-0000-0000-0002-000000000003'''),
  ('corrigir o local de um bloco realizado', 'update pos.events set location = ''sala 2'' where title = ''terminou'''),
  ('editar compromisso antigo', 'update pos.events set starts_at = now() - interval ''4 days'' where title = ''compromisso antigo'''),
  ('apagar compromisso antigo', 'delete from pos.events where title = ''compromisso antigo'''),
  ('responder item de proposta pendente', 'update pos.proposal_items set accepted = true, block_id = ''00000000-0000-0000-0002-000000000003'' where id = ''00000000-0000-0000-0005-000000000003'''),
  ('acrescentar item em proposta pendente', 'insert into pos.proposal_items (user_id, proposal_id, title, starts_at, ends_at) values (''00000000-0000-0000-0000-00000000000a'', ''00000000-0000-0000-0004-000000000003'', ''x'', now(), now() + interval ''1 hour'')')
) v(t, c);

-- Excluir a tarefa apaga o bloco futuro. O item da proposta continua, sem a ligação.
update pos.tasks set deleted_at = now() where title = 'ativa';
select pg_temp.confere('excluir a tarefa ainda limpa só o futuro',
  (select count(*) from pos.planned_blocks) = 2 and (select count(*) from pos.events where block_id is not null) = 2);
select pg_temp.confere('o item decidido ficou, sem o bloco apagado',
  (select block_id is null from pos.proposal_items where id = '00000000-0000-0000-0005-000000000001'));

select 'Todos os testes de histórico passaram' as resultado;
rollback;
