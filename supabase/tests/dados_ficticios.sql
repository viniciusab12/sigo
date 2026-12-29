-- Confere os dados de seed.sql. Só lê.
do $$
declare
  t regclass;
  n bigint;
begin
  for t in select oid::regclass from pg_class where relnamespace = 'pos'::regnamespace and relkind = 'r' loop
    execute format('select count(*) from %s', t) into n;
    if n = 0 then raise exception 'FALHOU: % está sem dados fictícios', t; end if;
  end loop;
  if exists (select 1 from pos.assessments group by subject_id having sum(max_points) > 100) then
    raise exception 'FALHOU: disciplina com mais de 100 pontos';
  end if;
  if (select sum(extract(epoch from ends_at - starts_at) / 60) + sum(coalesce(unplaced_minutes, 0)) from pos.proposal_items where assessment_id is not null) <> 240 then
    raise exception 'FALHOU: os blocos da prova e o que faltou não somam 4 horas';
  end if;
  if exists (select 1 from pos.events where block_id is not null and ends_at > now()) then
    raise exception 'FALHOU: bloco realizado ou perdido no futuro';
  end if;
  if exists (select 1 from pos.proposal_items a join pos.proposal_items b on a.id < b.id and a.starts_at < b.ends_at and b.starts_at < a.ends_at) then
    raise exception 'FALHOU: itens da proposta se sobrepõem';
  end if;
  if (select max(d) from (select sum(extract(epoch from ends_at - starts_at) / 60) d from pos.proposal_items group by (starts_at at time zone 'America/Sao_Paulo')::date) x) > 180 then
    raise exception 'FALHOU: proposta passa do limite diário';
  end if;
end;
$$;
select 'Dados fictícios conferidos' as resultado;
