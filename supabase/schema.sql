-- Bússola Financeira: banco de dados no Supabase
-- Rode este arquivo inteiro uma vez em: Supabase › SQL Editor › New query › Run.
-- Cada pessoa só lê e grava as próprias linhas (Row Level Security).

-- Configurações de cada pessoa (estratégia, metas, contas fixas, limites, cartões, preferências)
create table if not exists public.settings (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- Lançamentos (entradas e saídas)
create table if not exists public.transactions (
  user_id    uuid not null references auth.users(id) on delete cascade,
  id         text not null,
  data       jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- Quem está logado pode usar as tabelas; as regras abaixo limitam cada um às próprias linhas.
-- Quem não está logado (anon) não tem acesso nenhum.
grant select, insert, update, delete on public.settings, public.transactions to authenticated;
revoke all on public.settings, public.transactions from anon;

alter table public.settings     enable row level security;
alter table public.transactions enable row level security;

drop policy if exists "cada um acessa as proprias configuracoes" on public.settings;
create policy "cada um acessa as proprias configuracoes" on public.settings
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "cada um acessa os proprios lancamentos" on public.transactions;
create policy "cada um acessa os proprios lancamentos" on public.transactions
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Tempo real: o celular vê na hora o que foi lançado no computador (e vice-versa)
do $$
begin
  begin alter publication supabase_realtime add table public.settings;     exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.transactions; exception when duplicate_object then null; end;
end $$;
