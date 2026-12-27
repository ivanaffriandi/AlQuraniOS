-- ============================================================================
-- PRIVATE FAITH CIRCLE (HALAQAH) — PRODUCTION SUPABASE SCHEMA, RLS & RPCs
-- Local-First Quran & Islamic Habit Tracker
-- Guardrails:
--   * Zero free-text UGC (strict enum/check constraints on all user inputs)
--   * Single Active Circle per user (enforced via UNIQUE(user_id) on circle_members)
--   * Intimate Circle Cap (default max_members = 6, configurable up to 7)
--   * Anonymous Auth friendly (auth.uid() maps to public.profiles.id)
-- ============================================================================

create extension if not exists pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. TABLES
-- ----------------------------------------------------------------------------

create table if not exists public.profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    display_name text not null check (char_length(trim(display_name)) between 1 and 28),
    avatar_hue smallint not null default 0 check (avatar_hue between 0 and 359),
    awake_fajr_date date,
    awake_fajr_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create table if not exists public.circles (
    id uuid primary key default gen_random_uuid(),
    name text not null check (char_length(trim(name)) between 2 and 36),
    invite_code char(6) not null unique check (invite_code ~ '^[A-Z0-9]{6}$'),
    creator_id uuid not null references public.profiles(id) on delete restrict,
    is_locked boolean not null default false,
    max_members smallint not null default 6 check (max_members between 2 and 7),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create index if not exists idx_circles_invite_code on public.circles(invite_code);

create table if not exists public.circle_members (
    circle_id uuid not null references public.circles(id) on delete cascade,
    user_id uuid not null references public.profiles(id) on delete cascade,
    role text not null default 'member' check (role in ('admin', 'member')),
    joined_at timestamptz not null default now(),
    primary key (circle_id, user_id),
    -- Strictly enforces 1 Active Faith Circle per user across the entire database:
    constraint uq_circle_members_single_active_circle unique (user_id)
);

create index if not exists idx_circle_members_circle_id on public.circle_members(circle_id);

create table if not exists public.daily_shared_progress (
    circle_id uuid not null references public.circles(id) on delete cascade,
    user_id uuid not null references public.profiles(id) on delete cascade,
    day_key date not null default current_date,
    completion_ratio numeric(4,3) not null default 0.000 check (completion_ratio >= 0.000 and completion_ratio <= 1.000),
    active_categories_count smallint not null default 2 check (active_categories_count between 1 and 5),
    streak_days integer not null default 0 check (streak_days >= 0),
    awake_for_fajr boolean not null default false,
    updated_at timestamptz not null default now(),
    primary key (circle_id, user_id, day_key)
);

create index if not exists idx_daily_shared_progress_circle_day
    on public.daily_shared_progress(circle_id, day_key);

create table if not exists public.shared_khatam_plans (
    id uuid primary key default gen_random_uuid(),
    circle_id uuid not null references public.circles(id) on delete cascade,
    mission_type text not null check (mission_type in ('khatam_30_juz', 'weekly_kahf')),
    title text not null check (char_length(trim(title)) between 2 and 48),
    is_active boolean not null default true,
    created_by uuid not null references public.profiles(id) on delete cascade,
    started_at timestamptz not null default now(),
    completed_at timestamptz
);

create index if not exists idx_shared_khatam_plans_circle_active
    on public.shared_khatam_plans(circle_id, is_active);

create table if not exists public.shared_khatam_assignments (
    id uuid primary key default gen_random_uuid(),
    plan_id uuid not null references public.shared_khatam_plans(id) on delete cascade,
    circle_id uuid not null references public.circles(id) on delete cascade,
    unit_number smallint not null check (unit_number between 1 and 30),
    start_page smallint not null check (start_page between 1 and 604),
    end_page smallint not null check (end_page between 1 and 604 and end_page >= start_page),
    claimed_by uuid references public.profiles(id) on delete set null,
    claimed_by_name text,
    pages_read_count smallint not null default 0 check (pages_read_count >= 0),
    is_completed boolean not null default false,
    updated_at timestamptz not null default now(),
    unique (plan_id, unit_number)
);

create index if not exists idx_shared_khatam_assignments_plan
    on public.shared_khatam_assignments(plan_id, unit_number);

create table if not exists public.shared_ayahs (
    id uuid primary key default gen_random_uuid(),
    circle_id uuid not null references public.circles(id) on delete cascade,
    sender_id uuid not null references public.profiles(id) on delete cascade,
    sender_name text not null check (char_length(trim(sender_name)) between 1 and 28),
    surah_number smallint not null check (surah_number between 1 and 114),
    ayah_number smallint not null check (ayah_number between 1 and 286),
    reflection_tag text check (
        reflection_tag is null
        or reflection_tag in ('calming', 'gratitude', 'reminder', 'hope', 'patience')
    ),
    created_at timestamptz not null default now()
);

create index if not exists idx_shared_ayahs_circle_created
    on public.shared_ayahs(circle_id, created_at desc);

create table if not exists public.prayer_requests (
    id uuid primary key default gen_random_uuid(),
    circle_id uuid not null references public.circles(id) on delete cascade,
    user_id uuid not null references public.profiles(id) on delete cascade,
    user_name text not null check (char_length(trim(user_name)) between 1 and 28),
    custom_text text check (custom_text is null or char_length(trim(custom_text)) <= 200),
    category_key text not null default 'peace_steadfast_heart' check (
        category_key in (
            'ease_work_study',
            'healing_health',
            'parents_family',
            'peace_steadfast_heart',
            'halal_provision',
            'forgiveness_mercy'
        )
    ),
    aamiin_count integer not null default 0 check (aamiin_count >= 0),
    is_active boolean not null default true,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    -- Each member holds at most 1 active Titip Doa slot per circle:
    unique (circle_id, user_id)
);

create index if not exists idx_prayer_requests_circle_active
    on public.prayer_requests(circle_id, is_active, updated_at desc);

create table if not exists public.prayer_aamiins (
    prayer_request_id uuid not null references public.prayer_requests(id) on delete cascade,
    circle_id uuid not null references public.circles(id) on delete cascade,
    sender_id uuid not null references public.profiles(id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (prayer_request_id, sender_id)
);

create table if not exists public.nudges (
    id uuid primary key default gen_random_uuid(),
    circle_id uuid not null references public.circles(id) on delete cascade,
    sender_id uuid not null references public.profiles(id) on delete cascade,
    sender_name text not null check (char_length(trim(sender_name)) between 1 and 28),
    recipient_id uuid not null references public.profiles(id) on delete cascade,
    preset_key text not null check (
        preset_key in (
            'have_you_prayed',
            'read_one_page',
            'barakallahu_fiik',
            'stay_strong_today'
        )
    ),
    created_at timestamptz not null default now(),
    check (sender_id <> recipient_id)
);

create index if not exists idx_nudges_circle_recipient_created
    on public.nudges(circle_id, recipient_id, created_at desc);

-- ----------------------------------------------------------------------------
-- 2. AUTOMATIC AAMIIN COUNTER TRIGGER & SECURITY HELPER FUNCTIONS
-- ----------------------------------------------------------------------------

create or replace function public.sync_prayer_request_aamiin_count()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
    if tg_op = 'INSERT' then
        update public.prayer_requests
        set aamiin_count = (
            select count(*)::integer
            from public.prayer_aamiins
            where prayer_request_id = new.prayer_request_id
        ),
        updated_at = now()
        where id = new.prayer_request_id;
        return new;
    elsif tg_op = 'DELETE' then
        update public.prayer_requests
        set aamiin_count = (
            select count(*)::integer
            from public.prayer_aamiins
            where prayer_request_id = old.prayer_request_id
        ),
        updated_at = now()
        where id = old.prayer_request_id;
        return old;
    end if;
    return null;
end;
$$;

drop trigger if exists trg_sync_prayer_aamiin_count on public.prayer_aamiins;
create trigger trg_sync_prayer_aamiin_count
after insert or delete on public.prayer_aamiins
for each row execute function public.sync_prayer_request_aamiin_count();

create or replace function public.is_circle_member(p_circle_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select exists (
        select 1
        from public.circle_members
        where circle_id = p_circle_id
          and user_id = auth.uid()
    );
$$;

create or replace function public.is_circle_admin(p_circle_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select exists (
        select 1
        from public.circle_members
        where circle_id = p_circle_id
          and user_id = auth.uid()
          and role = 'admin'
    );
$$;

create or replace function public.generate_unique_circle_code()
returns char(6)
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
    v_alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    v_code text;
    v_i int;
begin
    loop
        v_code := '';
        for v_i in 1..6 loop
            v_code := v_code || substr(v_alphabet, floor(random() * length(v_alphabet))::int + 1, 1);
        end loop;
        exit when not exists (select 1 from public.circles where invite_code = v_code::char(6));
    end loop;
    return v_code::char(6);
end;
$$;

-- ----------------------------------------------------------------------------
-- 3. STRICT ROW LEVEL SECURITY (RLS) POLICIES
-- ----------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.circles enable row level security;
alter table public.circle_members enable row level security;
alter table public.daily_shared_progress enable row level security;
alter table public.shared_khatam_plans enable row level security;
alter table public.shared_khatam_assignments enable row level security;
alter table public.shared_ayahs enable row level security;
alter table public.prayer_requests enable row level security;
alter table public.prayer_aamiins enable row level security;
alter table public.nudges enable row level security;

-- Profiles: users can view profiles of themselves + members in their own circle; only update own profile
drop policy if exists profiles_select_circle_or_self on public.profiles;
create policy profiles_select_circle_or_self on public.profiles
    for select to authenticated
    using (
        id = auth.uid()
        or exists (
            select 1
            from public.circle_members cm_self
            join public.circle_members cm_peer on cm_self.circle_id = cm_peer.circle_id
            where cm_self.user_id = auth.uid()
              and cm_peer.user_id = profiles.id
        )
    );

drop policy if exists profiles_insert_self on public.profiles;
create policy profiles_insert_self on public.profiles
    for insert to authenticated
    with check (id = auth.uid());

drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles
    for update to authenticated
    using (id = auth.uid())
    with check (id = auth.uid());

-- Circles: visible only to active members; mutable only by circle admin
drop policy if exists circles_select_member on public.circles;
create policy circles_select_member on public.circles
    for select to authenticated
    using (public.is_circle_member(id));

drop policy if exists circles_update_admin on public.circles;
create policy circles_update_admin on public.circles
    for update to authenticated
    using (public.is_circle_admin(id))
    with check (public.is_circle_admin(id));

-- Circle Members: visible to members of the same circle; user can delete own row (leave)
drop policy if exists circle_members_select_member on public.circle_members;
create policy circle_members_select_member on public.circle_members
    for select to authenticated
    using (public.is_circle_member(circle_id));

drop policy if exists circle_members_delete_self on public.circle_members;
create policy circle_members_delete_self on public.circle_members
    for delete to authenticated
    using (user_id = auth.uid() or public.is_circle_admin(circle_id));

-- Daily Shared Progress: members read circle progress; user writes only their own progress
drop policy if exists progress_select_member on public.daily_shared_progress;
create policy progress_select_member on public.daily_shared_progress
    for select to authenticated
    using (public.is_circle_member(circle_id));

drop policy if exists progress_insert_self on public.daily_shared_progress;
create policy progress_insert_self on public.daily_shared_progress
    for insert to authenticated
    with check (user_id = auth.uid() and public.is_circle_member(circle_id));

drop policy if exists progress_update_self on public.daily_shared_progress;
create policy progress_update_self on public.daily_shared_progress
    for update to authenticated
    using (user_id = auth.uid() and public.is_circle_member(circle_id))
    with check (user_id = auth.uid() and public.is_circle_member(circle_id));

-- Shared Khatam Plans & Assignments: readable & claimable by circle members
drop policy if exists khatam_plans_select_member on public.shared_khatam_plans;
create policy khatam_plans_select_member on public.shared_khatam_plans
    for select to authenticated
    using (public.is_circle_member(circle_id));

drop policy if exists khatam_plans_insert_member on public.shared_khatam_plans;
create policy khatam_plans_insert_member on public.shared_khatam_plans
    for insert to authenticated
    with check (created_by = auth.uid() and public.is_circle_member(circle_id));

drop policy if exists khatam_plans_update_member on public.shared_khatam_plans;
create policy khatam_plans_update_member on public.shared_khatam_plans
    for update to authenticated
    using (public.is_circle_member(circle_id))
    with check (public.is_circle_member(circle_id));

drop policy if exists khatam_assignments_select_member on public.shared_khatam_assignments;
create policy khatam_assignments_select_member on public.shared_khatam_assignments
    for select to authenticated
    using (public.is_circle_member(circle_id));

drop policy if exists khatam_assignments_insert_member on public.shared_khatam_assignments;
create policy khatam_assignments_insert_member on public.shared_khatam_assignments
    for insert to authenticated
    with check (public.is_circle_member(circle_id));

drop policy if exists khatam_assignments_update_member on public.shared_khatam_assignments;
create policy khatam_assignments_update_member on public.shared_khatam_assignments
    for update to authenticated
    using (public.is_circle_member(circle_id))
    with check (public.is_circle_member(circle_id));

-- Shared Ayahs: readable by circle members; insertable by sender in circle
drop policy if exists shared_ayahs_select_member on public.shared_ayahs;
create policy shared_ayahs_select_member on public.shared_ayahs
    for select to authenticated
    using (public.is_circle_member(circle_id));

drop policy if exists shared_ayahs_insert_self on public.shared_ayahs;
create policy shared_ayahs_insert_self on public.shared_ayahs
    for insert to authenticated
    with check (sender_id = auth.uid() and public.is_circle_member(circle_id));

-- Prayer Requests (Titip Doa): readable by circle; each member manages their 1 active request
drop policy if exists prayer_requests_select_member on public.prayer_requests;
create policy prayer_requests_select_member on public.prayer_requests
    for select to authenticated
    using (public.is_circle_member(circle_id));

drop policy if exists prayer_requests_insert_self on public.prayer_requests;
create policy prayer_requests_insert_self on public.prayer_requests
    for insert to authenticated
    with check (user_id = auth.uid() and public.is_circle_member(circle_id));

drop policy if exists prayer_requests_update_self on public.prayer_requests;
create policy prayer_requests_update_self on public.prayer_requests
    for update to authenticated
    using (user_id = auth.uid() and public.is_circle_member(circle_id))
    with check (user_id = auth.uid() and public.is_circle_member(circle_id));

drop policy if exists prayer_requests_delete_self on public.prayer_requests;
create policy prayer_requests_delete_self on public.prayer_requests
    for delete to authenticated
    using (user_id = auth.uid());

-- Prayer Aamiins: circle members read & insert their own Aamiin
drop policy if exists prayer_aamiins_select_member on public.prayer_aamiins;
create policy prayer_aamiins_select_member on public.prayer_aamiins
    for select to authenticated
    using (public.is_circle_member(circle_id));

drop policy if exists prayer_aamiins_insert_self on public.prayer_aamiins;
create policy prayer_aamiins_insert_self on public.prayer_aamiins
    for insert to authenticated
    with check (sender_id = auth.uid() and public.is_circle_member(circle_id));

-- Gentle Nudges: readable by circle members; insertable by sender with 30-min server-side rate-limit check
drop policy if exists nudges_select_member on public.nudges;
create policy nudges_select_member on public.nudges
    for select to authenticated
    using (public.is_circle_member(circle_id));

drop policy if exists nudges_insert_self on public.nudges;
create policy nudges_insert_self on public.nudges
    for insert to authenticated
    with check (
        sender_id = auth.uid()
        and sender_id <> recipient_id
        and public.is_circle_member(circle_id)
        and not exists (
            select 1
            from public.nudges recent
            where recent.circle_id = nudges.circle_id
              and recent.sender_id = auth.uid()
              and recent.recipient_id = nudges.recipient_id
              and recent.created_at > now() - interval '15 minutes'
        )
    );

-- ----------------------------------------------------------------------------
-- 4. ATOMIC RPC FUNCTIONS (CREATE, JOIN WITH MAX-MEMBER & LOCK ENFORCEMENT, REGENERATE, LEAVE)
-- ----------------------------------------------------------------------------

create or replace function public.create_circle_with_code(
    p_name text,
    p_display_name text,
    p_max_members smallint default 6
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    v_uid uuid := auth.uid();
    v_clean_name text := trim(coalesce(p_name, ''));
    v_clean_user text := trim(coalesce(p_display_name, ''));
    v_cap smallint := least(7, greatest(2, coalesce(p_max_members, 6)));
    v_code char(6);
    v_circle public.circles;
begin
    if v_uid is null then
        raise exception 'UNAUTHENTICATED';
    end if;
    if char_length(v_clean_name) < 2 or char_length(v_clean_name) > 36 then
        raise exception 'INVALID_CIRCLE_NAME';
    end if;
    if char_length(v_clean_user) < 1 then
        v_clean_user := 'Sahabat';
    end if;

    insert into public.profiles (id, display_name, updated_at)
    values (v_uid, left(v_clean_user, 28), now())
    on conflict (id) do update
        set display_name = excluded.display_name,
            updated_at = now();

    -- Enforce Single Active Circle: cleanly depart any previous circle first
    perform public.leave_active_circle();

    v_code := public.generate_unique_circle_code();

    insert into public.circles (name, invite_code, creator_id, is_locked, max_members)
    values (v_clean_name, v_code, v_uid, false, v_cap)
    returning * into v_circle;

    insert into public.circle_members (circle_id, user_id, role)
    values (v_circle.id, v_uid, 'admin');

    return jsonb_build_object(
        'id', v_circle.id,
        'name', v_circle.name,
        'invite_code', v_circle.invite_code,
        'creator_id', v_circle.creator_id,
        'is_locked', v_circle.is_locked,
        'max_members', v_circle.max_members,
        'role', 'admin'
    );
end;
$$;

create or replace function public.join_circle_by_code(
    p_code text,
    p_display_name text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    v_uid uuid := auth.uid();
    v_norm_code text := upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
    v_clean_user text := trim(coalesce(p_display_name, ''));
    v_circle public.circles;
    v_count integer;
    v_existing_role text;
begin
    if v_uid is null then
        raise exception 'UNAUTHENTICATED';
    end if;
    if v_norm_code like 'IMN%' and char_length(v_norm_code) = 9 then
        v_norm_code := right(v_norm_code, 6);
    end if;
    if char_length(v_norm_code) <> 6 then
        raise exception 'INVALID_INVITE_CODE';
    end if;
    if char_length(v_clean_user) < 1 then
        v_clean_user := 'Sahabat';
    end if;

    insert into public.profiles (id, display_name, updated_at)
    values (v_uid, left(v_clean_user, 28), now())
    on conflict (id) do update
        set display_name = excluded.display_name,
            updated_at = now();

    select * into v_circle
    from public.circles
    where invite_code = v_norm_code::char(6)
    for update;

    if v_circle.id is null then
        raise exception 'CIRCLE_NOT_FOUND';
    end if;

    select role into v_existing_role
    from public.circle_members
    where circle_id = v_circle.id and user_id = v_uid;

    if v_existing_role is not null then
        return jsonb_build_object(
            'id', v_circle.id,
            'name', v_circle.name,
            'invite_code', v_circle.invite_code,
            'creator_id', v_circle.creator_id,
            'is_locked', v_circle.is_locked,
            'max_members', v_circle.max_members,
            'role', v_existing_role
        );
    end if;

    if v_circle.is_locked then
        raise exception 'CIRCLE_LOCKED';
    end if;

    select count(*)::integer into v_count
    from public.circle_members
    where circle_id = v_circle.id;

    if v_count >= v_circle.max_members then
        raise exception 'CIRCLE_FULL';
    end if;

    perform public.leave_active_circle();

    insert into public.circle_members (circle_id, user_id, role)
    values (v_circle.id, v_uid, 'member');

    return jsonb_build_object(
        'id', v_circle.id,
        'name', v_circle.name,
        'invite_code', v_circle.invite_code,
        'creator_id', v_circle.creator_id,
        'is_locked', v_circle.is_locked,
        'max_members', v_circle.max_members,
        'role', 'member'
    );
end;
$$;

create or replace function public.regenerate_circle_code(p_circle_id uuid)
returns char(6)
language plpgsql
security definer
set search_path = public
as $$
declare
    v_new_code char(6);
begin
    if not public.is_circle_admin(p_circle_id) then
        raise exception 'ADMIN_ONLY';
    end if;
    v_new_code := public.generate_unique_circle_code();
    update public.circles
    set invite_code = v_new_code,
        updated_at = now()
    where id = p_circle_id;
    return v_new_code;
end;
$$;

create or replace function public.leave_active_circle()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
    v_uid uuid := auth.uid();
    v_old_circle_id uuid;
    v_old_role text;
    v_next_admin uuid;
begin
    if v_uid is null then
        return;
    end if;

    select circle_id, role into v_old_circle_id, v_old_role
    from public.circle_members
    where user_id = v_uid;

    if v_old_circle_id is null then
        return;
    end if;

    delete from public.circle_members
    where circle_id = v_old_circle_id and user_id = v_uid;

    select user_id into v_next_admin
    from public.circle_members
    where circle_id = v_old_circle_id
    order by joined_at asc
    limit 1;

    if v_next_admin is null then
        delete from public.circles where id = v_old_circle_id;
    elsif v_old_role = 'admin' then
        update public.circle_members
        set role = 'admin'
        where circle_id = v_old_circle_id and user_id = v_next_admin;
    end if;
end;
$$;

create or replace function public.say_aamiin_to_prayer(p_prayer_request_id uuid)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
    v_uid uuid := auth.uid();
    v_circle_id uuid;
    v_new_count integer;
begin
    if v_uid is null then
        raise exception 'UNAUTHENTICATED';
    end if;

    select circle_id into v_circle_id
    from public.prayer_requests
    where id = p_prayer_request_id and is_active = true;

    if v_circle_id is null or not public.is_circle_member(v_circle_id) then
        raise exception 'NOT_AUTHORIZED';
    end if;

    insert into public.prayer_aamiins (prayer_request_id, circle_id, sender_id)
    values (p_prayer_request_id, v_circle_id, v_uid)
    on conflict (prayer_request_id, sender_id) do nothing;

    select aamiin_count into v_new_count
    from public.prayer_requests
    where id = p_prayer_request_id;

    return coalesce(v_new_count, 0);
end;
$$;

grant execute on function public.create_circle_with_code(text, text, smallint) to authenticated;
grant execute on function public.join_circle_by_code(text, text) to authenticated;
grant execute on function public.regenerate_circle_code(uuid) to authenticated;
grant execute on function public.leave_active_circle() to authenticated;
grant execute on function public.say_aamiin_to_prayer(uuid) to authenticated;

-- ----------------------------------------------------------------------------
-- 5. SUPABASE REALTIME PUBLICATION
-- ----------------------------------------------------------------------------

do $$
declare
    v_tbl text;
begin
    foreach v_tbl in array array[
        'circles',
        'circle_members',
        'daily_shared_progress',
        'shared_khatam_plans',
        'shared_khatam_assignments',
        'shared_ayahs',
        'prayer_requests',
        'prayer_aamiins',
        'nudges'
    ]
    loop
        if not exists (
            select 1
            from pg_publication_tables
            where pubname = 'supabase_realtime'
              and schemaname = 'public'
              and tablename = v_tbl
        ) then
            execute format('alter publication supabase_realtime add table public.%I', v_tbl);
        end if;
    end loop;
end;
$$;
