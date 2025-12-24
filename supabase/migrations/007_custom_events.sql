-- Custom Events Table
-- Used for application-level events like friend requests, game invites, etc.
-- Applications implement their own event handling logic

create table custom_events (
  id uuid primary key default uuid_generate_v4(),
  event_type text not null,
  from_user_id uuid not null references profiles(id) on delete cascade,
  to_user_id uuid not null references profiles(id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamp with time zone default now() not null
);

-- Indexes for efficient querying
create index idx_custom_events_to_user on custom_events(to_user_id, created_at desc);
create index idx_custom_events_from_user on custom_events(from_user_id, created_at desc);
create index idx_custom_events_type on custom_events(event_type);

-- RLS Policies
alter table custom_events enable row level security;

-- Users can read events sent to them
create policy "Users can view events sent to them"
  on custom_events for select
  using (auth.uid() = to_user_id);

-- Users can read events they sent
create policy "Users can view events they sent"
  on custom_events for select
  using (auth.uid() = from_user_id);

-- Users can send events to others (but not to themselves - enforced in app)
create policy "Users can send events"
  on custom_events for insert
  with check (auth.uid() = from_user_id);

-- Users can delete events sent to them (mark as processed)
create policy "Users can delete events sent to them"
  on custom_events for delete
  using (auth.uid() = to_user_id);

-- Users can delete events they sent (cancel)
create policy "Users can delete events they sent"
  on custom_events for delete
  using (auth.uid() = from_user_id);
