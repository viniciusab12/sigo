-- Tentativas de falsificar o usuário depois que a sessão já está sob controle do atacante.
-- Supõe o pior caso: alguém executa SQL livre com o papel pos_user. Tudo é desfeito no final.
begin;

create function pg_temp.confere(teste text, ok boolean) returns void
language plpgsql as $$
begin
  if ok is not true then raise exception 'FALHOU: %', teste; end if;
end $$;

insert into pos_private.context_keys (secret) values (convert_to('chave-de-teste-com-mais-de-32-bytes!', 'UTF8'));
create function pg_temp.assina(u text, segundos int, chave text) returns text
language sql as $$
  select b || '.' || encode(extensions.hmac(b, chave, 'sha256'), 'hex')
  from (select u || '.' || (extract(epoch from now())::bigint + segundos)::text as b) x
$$;

insert into auth.users (id) values ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b');
insert into pos.tasks (user_id, title) values
  ('00000000-0000-0000-0000-00000000000a', 'de A'), ('00000000-0000-0000-0000-00000000000b', 'segredo de B');

-- Entra como A, executa o ataque e tenta ler. Devolve o que foi lido, ou o código do erro.
create function pg_temp.ataque(comando text) returns text
language plpgsql as $$
declare
  lido text;
begin
  perform set_config('pos.context', pg_temp.assina('00000000-0000-0000-0000-00000000000a', 60, 'chave-de-teste-com-mais-de-32-bytes!'), true);
  begin
    set local role pos_user;
    execute comando;
    execute 'select string_agg(title, '','') from pos.tasks' into lido;
    reset role;
  exception when others then
    lido := sqlstate;
  end;
  reset role;
  perform set_config('pos.context', '', true);
  return coalesce(lido, 'nada');
end $$;

-- 42501 é o código de permissão negada.
create function pg_temp.bloqueia(teste text, comando text) returns void
language plpgsql as $$
declare
  r text := pg_temp.ataque(comando);
begin
  if r <> '42501' then raise exception 'FALHOU: % | resultado: %', teste, r; end if;
end $$;

select pg_temp.confere('sem ataque, A lê só o que é seu', pg_temp.ataque('select 1') = 'de A');

-- Trocar o usuário sem ter a chave
select pg_temp.confere('nome antigo da configuração', pg_temp.ataque($$select set_config('pos.user_id', '00000000-0000-0000-0000-00000000000b', true)$$) = 'de A');
select pg_temp.confere('contexto apagado', pg_temp.ataque($$select set_config('pos.context', '', true)$$) = 'nada');
select pg_temp.bloqueia('contexto de B sem assinatura', $$select set_config('pos.context', '00000000-0000-0000-0000-00000000000b', true)$$);
select pg_temp.bloqueia('contexto de B com a assinatura de A', $$select set_config('pos.context', replace(current_setting('pos.context'), '00000000000a', '00000000000b'), true)$$);
select pg_temp.bloqueia('validade alterada', $$select set_config('pos.context', split_part(current_setting('pos.context'), '.', 1) || '.99999999999.' || split_part(current_setting('pos.context'), '.', 3), true)$$);
select pg_temp.bloqueia('assinatura inventada', $$select set_config('pos.context', '00000000-0000-0000-0000-00000000000b.99999999999.' || repeat('0', 64), true)$$);
select pg_temp.bloqueia('texto no lugar do usuário', $$select set_config('pos.context', 'x'' or true --', true)$$);

-- Assinaturas que a API não deveria produzir
select pg_temp.bloqueia('contexto verdadeiro, mas vencido', format($$select set_config('pos.context', %L, true)$$, pg_temp.assina('00000000-0000-0000-0000-00000000000b', -1, 'chave-de-teste-com-mais-de-32-bytes!')));
select pg_temp.bloqueia('contexto verdadeiro com validade longa demais', format($$select set_config('pos.context', %L, true)$$, pg_temp.assina('00000000-0000-0000-0000-00000000000b', 86400, 'chave-de-teste-com-mais-de-32-bytes!')));
select pg_temp.bloqueia('assinado com outra chave', format($$select set_config('pos.context', %L, true)$$, pg_temp.assina('00000000-0000-0000-0000-00000000000b', 60, 'outra-chave-qualquer-com-mais-de-32-bytes')));

-- Chegar até a chave ou desmontar a proteção
select pg_temp.bloqueia('ler a chave', 'select secret from pos_private.context_keys');
select pg_temp.bloqueia('inserir outra chave', $$insert into pos_private.context_keys (secret) values ('x')$$);
select pg_temp.bloqueia('substituir a função', $$create or replace function pos.current_user_id() returns uuid language sql as 'select ''00000000-0000-0000-0000-00000000000b''::uuid'$$);
select pg_temp.bloqueia('remover a política', 'drop policy owner_only on pos.tasks');
select pg_temp.bloqueia('desligar o RLS', 'alter table pos.tasks disable row level security');
select pg_temp.bloqueia('criar função em pos', $$create function pos.x() returns int language sql as 'select 1'$$);
select pg_temp.bloqueia('ler as contas', 'select id from auth.users');

-- Enganar a função com objetos temporários
select pg_temp.bloqueia('tabela temporária com o nome da tabela de chaves', $$
  create temp table context_keys as select convert_to('minha', 'UTF8') as secret;
  select set_config('pos.context', b || '.' || encode(sha256(convert_to(b, 'UTF8')), 'hex'), true) from (select '00000000-0000-0000-0000-00000000000b.99999999999' as b) x$$);
select pg_temp.bloqueia('operador temporário que sempre aceita', $$
  create function pg_temp.sim(text, text) returns boolean language sql as 'select true';
  create operator pg_temp.= (leftarg = text, rightarg = text, function = pg_temp.sim);
  set local search_path = pg_temp, pg_catalog;
  select set_config('pos.context', '00000000-0000-0000-0000-00000000000b.99999999999.' || repeat('0', 64), true)$$);

-- A função é a esperada: só ela lê a chave, com caminho de busca fixo
select pg_temp.confere('função protegida', (
  select p.prosecdef and 'search_path=pg_catalog, pg_temp' = any (p.proconfig) and not has_function_privilege('anon', p.oid, 'execute')
  from pg_proc p where p.oid = 'pos.current_user_id()'::regprocedure));

select 'Todos os testes de falsificação passaram' as resultado;
rollback;
