-- Nexxa AI project update: database setup (already run on project rnwyahcimnhrpgzylcad, 10 Dec 2026)
-- The web page fills the empty tables with the starting schedule on its first load.
create table if not exists public.tasks (id text primary key, t text not null, g text not null default 'doc', d text not null default '', ps date not null, pe date not null, as_ date, ae date, s text not null default 'todo' check (s in ('todo','doing','review','done')), ev text not null default '', updated_at timestamptz not null default now());
create table if not exists public.meetings (id text primary key, d date not null, od date not null, f text not null, q jsonb not null default '[]', n text not null default '', ok boolean not null default false, hol text, updated_at timestamptz not null default now());
create table if not exists public.meeting_files (id uuid primary key default gen_random_uuid(), meeting_id text not null references public.meetings(id) on delete cascade, name text not null, path text not null unique, size bigint not null default 0, mime text, created_at timestamptz not null default now());

-- Public site with no login: anyone with the link can read and edit.
alter table public.tasks enable row level security;
alter table public.meetings enable row level security;
alter table public.meeting_files enable row level security;
create policy tasks_all on public.tasks for all to anon, authenticated using (true) with check (true);
create policy meetings_all on public.meetings for all to anon, authenticated using (true) with check (true);
create policy files_all on public.meeting_files for all to anon, authenticated using (true) with check (true);

-- Attachments: public bucket, 50 MB per file
insert into storage.buckets (id, name, public, file_size_limit) values ('nexxa-files', 'nexxa-files', true, 52428800) on conflict (id) do nothing;
create policy nexxa_files_read on storage.objects for select to anon, authenticated using (bucket_id = 'nexxa-files');
create policy nexxa_files_insert on storage.objects for insert to anon, authenticated with check (bucket_id = 'nexxa-files');
create policy nexxa_files_delete on storage.objects for delete to anon, authenticated using (bucket_id = 'nexxa-files');

-- Editable checklist per meeting (added 10 Dec 2026)
alter table public.meetings add column if not exists items jsonb not null default '[]';

-- Tasks taken off a meeting agenda (added 10 Dec 2026)
alter table public.meetings add column if not exists hide jsonb not null default '[]';
