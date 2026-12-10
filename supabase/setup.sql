-- Borrowed Time: internet rooms
-- Paste this whole file into Supabase › SQL Editor › New query, then click Run. Safe to run again.
--
-- How it works: each room is one row holding the room as JSON plus a revision number.
-- Phones apply the room rules locally (the same tested Swift code) and save with a
-- compare-and-swap on the revision. If two friends approve the same ask at once, only one
-- save wins; the other phone reloads, re-applies, and gets "Someone already said yes".
-- Tables are locked (row level security, no policies). The app can only call the functions
-- below, and every function needs the room code.

create table if not exists public.bt_rooms (
    code        text primary key check (code ~ '^[A-Z0-9]{5,6}$'),
    state       jsonb       not null,
    revision    bigint      not null default 0,
    created_at  timestamptz not null default now(),
    updated_at  timestamptz not null default now()
);

create table if not exists public.bt_photos (
    id          text primary key check (id ~ '^[A-Za-z0-9-]{8,64}$'),
    room_code   text not null references public.bt_rooms(code) on delete cascade,
    jpeg_base64 text not null,
    created_at  timestamptz not null default now()
);

create index if not exists bt_photos_room_idx on public.bt_photos(room_code);

alter table public.bt_rooms  enable row level security;
alter table public.bt_photos enable row level security;
revoke all on public.bt_rooms  from anon, authenticated;
revoke all on public.bt_photos from anon, authenticated;

-- Create a room. Returns false if the code is taken (the app picks another).
create or replace function public.bt_create_room(p_code text, p_state jsonb)
returns boolean
language plpgsql security definer set search_path = public
as $$
begin
    if octet_length(p_state::text) > 512000 then
        raise exception 'room too large';
    end if;
    -- Tidy up rooms nobody has touched for 30 days.
    delete from bt_rooms where updated_at < now() - interval '30 days';
    insert into bt_rooms(code, state, revision)
    values (upper(p_code), p_state, coalesce((p_state->>'revision')::bigint, 0))
    on conflict (code) do nothing;
    return found;
end;
$$;

-- Read a room. Returns null if there is no such room, {"revision": n} if nothing changed
-- since p_since, or {"revision": n, "state": {...}} when there is something new.
create or replace function public.bt_get_room(p_code text, p_since bigint default -1)
returns jsonb
language sql stable security definer set search_path = public
as $$
    select case
        when r.revision > p_since then jsonb_build_object('revision', r.revision, 'state', r.state)
        else jsonb_build_object('revision', r.revision)
    end
    from bt_rooms r
    where r.code = upper(p_code);
$$;

-- Save a room only if nobody else saved since p_expected. Returns true if saved.
create or replace function public.bt_save_room(p_code text, p_expected bigint, p_state jsonb)
returns boolean
language plpgsql security definer set search_path = public
as $$
declare
    new_revision bigint := (p_state->>'revision')::bigint;
begin
    if octet_length(p_state::text) > 512000 then
        raise exception 'room too large';
    end if;
    if new_revision is null or new_revision <= p_expected then
        raise exception 'revision must increase';
    end if;
    update bt_rooms
       set state = p_state, revision = new_revision, updated_at = now()
     where code = upper(p_code) and revision = p_expected;
    return found;
end;
$$;

-- Store a beg photo (base64 JPEG, about 300 KB) for a room.
create or replace function public.bt_put_photo(p_code text, p_id text, p_jpeg_base64 text)
returns boolean
language plpgsql security definer set search_path = public
as $$
begin
    if octet_length(p_jpeg_base64) > 3000000 then
        raise exception 'photo too large';
    end if;
    if not exists (select 1 from bt_rooms where code = upper(p_code)) then
        return false;
    end if;
    -- Asks expire at midnight, so photos older than three days are never needed.
    delete from bt_photos where created_at < now() - interval '3 days';
    insert into bt_photos(id, room_code, jpeg_base64)
    values (p_id, upper(p_code), p_jpeg_base64)
    on conflict (id) do nothing;
    return true;
end;
$$;

create or replace function public.bt_get_photo(p_code text, p_id text)
returns text
language sql stable security definer set search_path = public
as $$
    select jpeg_base64 from bt_photos where id = p_id and room_code = upper(p_code);
$$;

revoke all on function public.bt_create_room(text, jsonb)        from public;
revoke all on function public.bt_get_room(text, bigint)          from public;
revoke all on function public.bt_save_room(text, bigint, jsonb)  from public;
revoke all on function public.bt_put_photo(text, text, text)     from public;
revoke all on function public.bt_get_photo(text, text)           from public;
grant execute on function public.bt_create_room(text, jsonb)       to anon, authenticated;
grant execute on function public.bt_get_room(text, bigint)         to anon, authenticated;
grant execute on function public.bt_save_room(text, bigint, jsonb) to anon, authenticated;
grant execute on function public.bt_put_photo(text, text, text)    to anon, authenticated;
grant execute on function public.bt_get_photo(text, text)          to anon, authenticated;
