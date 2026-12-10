-- Arabia Quest initial schema. Apply in Supabase SQL Editor.
-- IMPORTANT: validate policies with separate student and teacher test accounts before public launch.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  nickname text not null default 'Petualang',
  role text not null default 'student' check (role in ('student','teacher','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  join_code text not null unique,
  created_at timestamptz not null default now()
);

create table if not exists public.class_members (
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (class_id, student_id)
);

create table if not exists public.missions (
  id text primary key,
  world_id text not null,
  grade smallint not null check (grade between 7 and 12),
  semester smallint not null check (semester in (1,2)),
  mission_number smallint not null check (mission_number between 1 and 6),
  title text not null,
  content jsonb not null default '{}'::jsonb,
  publication_status text not null default 'draft' check (publication_status in ('draft','in_review','published','rejected')),
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.mission_attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  mission_id text not null references public.missions(id),
  score numeric(5,2) not null check (score between 0 and 100),
  xp_earned integer not null default 0,
  answers jsonb not null default '{}'::jsonb,
  completed_at timestamptz not null default now()
);

create table if not exists public.student_progress (
  student_id uuid not null references public.profiles(id) on delete cascade,
  world_id text not null,
  grade smallint not null check (grade between 7 and 12),
  xp integer not null default 0,
  coins integer not null default 0,
  stars integer not null default 0,
  unlocked_mission smallint not null default 1,
  updated_at timestamptz not null default now(),
  primary key (student_id, world_id, grade)
);

create table if not exists public.review_items (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  mission_id text references public.missions(id) on delete set null,
  item_key text not null,
  item_content jsonb not null default '{}'::jsonb,
  review_count integer not null default 0,
  last_seen_at timestamptz not null default now(),
  unique (student_id, item_key)
);

create table if not exists public.vocabulary (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  arabic text not null,
  meaning text not null,
  source_mission_id text references public.missions(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (student_id, arabic)
);

create table if not exists public.teacher_assignments (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  mission_id text not null references public.missions(id),
  due_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.audio_assets (
  id uuid primary key default gen_random_uuid(),
  mission_id text not null references public.missions(id) on delete cascade,
  storage_path text not null,
  transcript text,
  audio_kind text not null default 'human' check (audio_kind in ('human','tts_fallback')),
  uploaded_by uuid not null references public.profiles(id),
  approved boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.classes enable row level security;
alter table public.class_members enable row level security;
alter table public.missions enable row level security;
alter table public.mission_attempts enable row level security;
alter table public.student_progress enable row level security;
alter table public.review_items enable row level security;
alter table public.vocabulary enable row level security;
alter table public.teacher_assignments enable row level security;
alter table public.audio_assets enable row level security;

-- Profiles: user sees/updates own profile; role cannot be changed by user.
create policy "profile read own" on public.profiles for select using (auth.uid() = id);
create policy "profile insert own as student" on public.profiles for insert
  with check (auth.uid() = id and role = 'student');
create policy "profile update own" on public.profiles for update
  using (auth.uid() = id) with check (auth.uid() = id);

-- Prevent users from changing their own role through the client.
create or replace function public.prevent_self_role_change()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() = old.id and new.role <> old.role then
    raise exception 'Role changes must be performed by an administrator';
  end if;
  return new;
end;
$$;

drop trigger if exists prevent_profile_role_change on public.profiles;
create trigger prevent_profile_role_change before update on public.profiles
for each row execute procedure public.prevent_self_role_change();

-- Classes: teachers only manage their own classes.
create policy "teacher reads own classes" on public.classes for select
  using (teacher_id = auth.uid());
create policy "teacher creates own classes" on public.classes for insert
  with check (teacher_id = auth.uid() and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')));
create policy "teacher updates own classes" on public.classes for update
  using (teacher_id = auth.uid()) with check (teacher_id = auth.uid());

-- Students can see their own membership; teachers can see membership for their classes.
create policy "member student or class teacher reads" on public.class_members for select
  using (student_id = auth.uid() or exists (
    select 1 from public.classes c where c.id = class_id and c.teacher_id = auth.uid()
  ));
create policy "student joins class" on public.class_members for insert
  with check (student_id = auth.uid() and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student'));

-- Published content is readable to signed-in users. Content editing reserved to teacher/admin.
create policy "read published missions" on public.missions for select
  using (publication_status = 'published' or exists (
    select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')
  ));
create policy "teacher creates missions" on public.missions for insert
  with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')));
create policy "teacher updates missions" on public.missions for update
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')));

create policy "student reads own attempts" on public.mission_attempts for select using (student_id = auth.uid());
create policy "student inserts own attempts" on public.mission_attempts for insert with check (student_id = auth.uid());
create policy "student reads own progress" on public.student_progress for select using (student_id = auth.uid());
create policy "student updates own progress" on public.student_progress for all using (student_id = auth.uid()) with check (student_id = auth.uid());
create policy "student manages own review" on public.review_items for all using (student_id = auth.uid()) with check (student_id = auth.uid());
create policy "student manages own vocabulary" on public.vocabulary for all using (student_id = auth.uid()) with check (student_id = auth.uid());

create policy "teacher manages assignments for own classes" on public.teacher_assignments for all
  using (teacher_id = auth.uid() and exists (select 1 from public.classes c where c.id = class_id and c.teacher_id = auth.uid()))
  with check (teacher_id = auth.uid() and exists (select 1 from public.classes c where c.id = class_id and c.teacher_id = auth.uid()));

create policy "read approved audio" on public.audio_assets for select using (
  approved = true or uploaded_by = auth.uid()
);
create policy "teacher uploads audio" on public.audio_assets for insert with check (
  uploaded_by = auth.uid() and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin'))
);

-- Trigger: every newly authenticated account gets a student profile.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, nickname, role)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'full_name','Petualang'), 'student')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- NOTE: role elevation must be performed only by a trusted administrator through
-- Supabase SQL/dashboard or a protected server-side admin workflow. Never expose service_role.
