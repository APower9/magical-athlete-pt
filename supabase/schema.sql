-- Imagens das cartas compartilhadas com todos.
-- Todos podem ver. Só quem está em public.editores pode trocar ou apagar.
-- Rodar no Supabase: SQL Editor > New query > colar tudo > Run. Pode rodar mais de uma vez.
begin;

create table if not exists public.editores (
  user_id uuid primary key references auth.users (id) on delete cascade
);

create table if not exists public.cartas_img (
  carta text primary key check (carta in (
    'Alchemist', 'Baba Yaga', 'Banana', 'Blimp', 'Centaur', 'Cheerleader',
    'Coach', 'Copycat', 'Dicemonger', 'Duelist', 'Egg', 'Flip Flop',
    'Genius', 'Gunk', 'Hare', 'Heckler', 'Huge Baby', 'Hypnotist',
    'Inchworm', 'Lackey', 'Leaptoad', 'Legs', 'Lovable Loser', 'Magician',
    'Mastermind', 'M.O.U.T.H.', 'Party Animal', 'Rocket Scientist', 'Romantic', 'Scoocher',
    'Sisyphus', 'Skipper', 'Stickler', 'Suckerfish', 'Third Wheel', 'Twin'
  )),
  arquivo text not null unique check (arquivo ~ '^[a-z0-9-]+\.jpg$'),
  atualizado_em timestamptz not null default now()
);

alter table public.editores enable row level security;
alter table public.cartas_img enable row level security;

revoke all on public.editores, public.cartas_img from anon, authenticated;
grant select on public.cartas_img to anon, authenticated;
grant insert, update, delete on public.cartas_img to authenticated;
grant select on public.editores to authenticated;

-- Cada pessoa só enxerga a própria linha. Ninguém vira editor pelo app.
drop policy if exists "ver se sou editor" on public.editores;
create policy "ver se sou editor" on public.editores
  for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "todos veem" on public.cartas_img;
create policy "todos veem" on public.cartas_img
  for select to anon, authenticated using (true);

drop policy if exists "editores mudam" on public.cartas_img;
create policy "editores mudam" on public.cartas_img
  for all to authenticated
  using (exists (select 1 from public.editores where user_id = (select auth.uid())))
  with check (exists (select 1 from public.editores where user_id = (select auth.uid())));

-- Arquivos: leitura pública, só JPEG, até 1 MB.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('cartas', 'cartas', true, 1048576, array['image/jpeg'])
on conflict (id) do update set public = excluded.public,
  file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "editores mudam arquivos de cartas" on storage.objects;
create policy "editores mudam arquivos de cartas" on storage.objects
  for all to authenticated
  using (bucket_id = 'cartas' and exists (select 1 from public.editores where user_id = (select auth.uid())))
  with check (bucket_id = 'cartas' and exists (select 1 from public.editores where user_id = (select auth.uid())));

commit;

-- Depois de criar seu usuário em Authentication > Users, torne-o editor:
-- insert into public.editores (user_id) values ('COLE-AQUI-O-USER-UID');
