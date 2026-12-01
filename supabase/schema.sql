-- You vs You — Supabase schema (run once in Supabase › SQL editor).
-- One generic, owner-scoped table holds every collection as JSON documents.
-- Local-first sync: the app pushes dirty rows (upsert) and pulls rows whose
-- server-side `synced_at` is newer than its cursor. Conflicts: last write wins
-- on `updated_ms` (enforced below so an older device can never overwrite newer data).

create table if not exists public.records (
  owner       uuid        not null default auth.uid() references auth.users(id) on delete cascade,
  collection  text        not null,
  id          text        not null,
  data        jsonb       not null default '{}'::jsonb,
  updated_ms  bigint      not null default 0,
  deleted     boolean     not null default false,
  synced_at   timestamptz not null default clock_timestamp(),
  primary key (collection, id)
);

create index if not exists records_owner_synced_idx on public.records (owner, synced_at);

-- Keep synced_at monotonic and refuse stale writes (last-write-wins).
create or replace function public.records_before_write() returns trigger
language plpgsql as $$
begin
  if tg_op = 'UPDATE' and new.updated_ms < old.updated_ms then
    return old; -- ignore an older version
  end if;
  new.owner := coalesce(new.owner, auth.uid());
  new.synced_at := clock_timestamp();
  return new;
end $$;

drop trigger if exists records_before_write on public.records;
create trigger records_before_write
  before insert or update on public.records
  for each row execute function public.records_before_write();

-- Row Level Security: only the signed-in owner can see or change rows.
alter table public.records enable row level security;

drop policy if exists "owner read"   on public.records;
drop policy if exists "owner insert" on public.records;
drop policy if exists "owner update" on public.records;
drop policy if exists "owner delete" on public.records;

create policy "owner read"   on public.records for select using (owner = auth.uid());
create policy "owner insert" on public.records for insert with check (owner = auth.uid());
create policy "owner update" on public.records for update using (owner = auth.uid()) with check (owner = auth.uid());
create policy "owner delete" on public.records for delete using (owner = auth.uid());

-- The anon role gets nothing: every request must carry the user's JWT.
revoke all on public.records from anon;
grant select, insert, update, delete on public.records to authenticated;

-- Optional housekeeping: purge tombstones older than 90 days.
-- select cron.schedule('nizam-purge', '0 3 * * 0',
--   $$delete from public.records where deleted and synced_at < now() - interval '90 days'$$);
