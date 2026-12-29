-- Esquema próprio do SIGO. Ele não deve ser exposto na API automática do Supabase.
create schema pos;
revoke all on schema pos from public;

-- Atualiza a coluna updated_at em toda alteração.
create function pos.set_updated_at() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := pg_catalog.now();
  return new;
end;
$$;
revoke all on function pos.set_updated_at() from public;
