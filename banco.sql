-- Convite na fazenda: dados de cada festa, sincronizados entre quem tem o link.
-- Rode uma vez no SQL Editor do Supabase. Pode rodar de novo sem perder dados.
-- Só cria o esquema "convite" e as funções convite_ler e convite_gravar;
-- não toca em nenhuma outra tabela do projeto.
begin;

create schema if not exists convite;
revoke all on schema convite from public;

create table if not exists convite.festas (
  id bytea primary key,               -- sha256 do código do link; o código em si não é guardado
  rev bigint not null default 0,
  criada timestamptz not null default now()
);
create table if not exists convite.docs (
  festa bytea not null references convite.festas(id) on delete cascade,
  chave text not null,
  dados jsonb not null,
  rev bigint not null,
  primary key (festa, chave)
);
alter table convite.festas enable row level security;
alter table convite.docs enable row level security;
revoke all on all tables in schema convite from public;

-- Tudo o que mudou na festa depois da revisão p_desde.
create or replace function public.convite_ler(p_festa text, p_desde bigint default 0)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare f bytea; r jsonb;
begin
  if p_festa is null or p_festa !~ '^[A-Za-z0-9]{24}$' then
    raise exception 'codigo invalido' using errcode = '22023';
  end if;
  f := sha256(convert_to(p_festa, 'UTF8'));
  select jsonb_build_object(
    'rev', coalesce(max(d.rev), coalesce(p_desde, 0)),
    'docs', coalesce(jsonb_object_agg(d.chave, jsonb_build_object('r', d.rev, 'd', d.dados)), '{}'::jsonb))
  into r from convite.docs d where d.festa = f and d.rev > coalesce(p_desde, 0);
  return r;
end $$;

-- Junta os campos alterados ao que já existe, para duas pessoas não se atropelarem.
create or replace function public.convite_gravar(p_festa text, p_chave text, p_patch jsonb)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare f bytea; v bigint; j jsonb;
begin
  if p_festa is null or p_festa !~ '^[A-Za-z0-9]{24}$' then
    raise exception 'codigo invalido' using errcode = '22023';
  end if;
  if p_chave is null or p_chave !~ '^(painel|hoteis|tarefas|convidados)/[A-Za-z0-9_-]{1,64}$'
     or p_patch is null or jsonb_typeof(p_patch) <> 'object' or length(p_patch::text) > 6000 then
    raise exception 'dado invalido' using errcode = '22023';
  end if;
  f := sha256(convert_to(p_festa, 'UTF8'));
  if not exists (select 1 from convite.festas where id = f) then
    if (select count(*) from convite.festas) >= 1000 then
      raise exception 'limite de festas' using errcode = '54000';
    end if;
    insert into convite.festas (id) values (f) on conflict do nothing;
  end if;
  update convite.festas set rev = rev + 1 where id = f returning rev into v;  -- trava a festa até o fim
  insert into convite.docs as d (festa, chave, dados, rev) values (f, p_chave, p_patch, v)
    on conflict (festa, chave) do update set dados = d.dados || excluded.dados, rev = excluded.rev
    returning d.dados into j;
  if (select count(*) > 600 or sum(length(dados::text)) > 150000 from convite.docs where festa = f) then
    raise exception 'festa cheia' using errcode = '54000';
  end if;
  return jsonb_build_object('r', v, 'd', j);
end $$;

revoke all on function public.convite_ler(text, bigint) from public;
revoke all on function public.convite_gravar(text, text, jsonb) from public;
grant execute on function public.convite_ler(text, bigint) to anon, authenticated;
grant execute on function public.convite_gravar(text, text, jsonb) to anon, authenticated;

commit;
notify pgrst, 'reload schema';
