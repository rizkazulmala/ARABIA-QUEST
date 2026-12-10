-- Additional secure workflows for class joining and teacher-scoped reporting.
-- Run after 001_initial_schema.sql.

-- Students join using a code without gaining direct read access to all class records.
drop policy if exists "student joins class" on public.class_members;
create or replace function public.join_class_by_code(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_class public.classes%rowtype;
  v_role text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select role into v_role from public.profiles where id = auth.uid();
  if v_role <> 'student' then raise exception 'Only student accounts can join a class'; end if;
  select * into v_class from public.classes where upper(join_code) = upper(trim(p_code)) limit 1;
  if v_class.id is null then raise exception 'Class code not found'; end if;
  insert into public.class_members(class_id, student_id)
  values (v_class.id, auth.uid()) on conflict do nothing;
  return jsonb_build_object('class_id',v_class.id,'class_name',v_class.name);
end;
$$;
revoke all on function public.join_class_by_code(text) from public;
grant execute on function public.join_class_by_code(text) to authenticated;

-- Teacher can read profiles of students in their own classes only.
create policy "teacher reads own class student profiles" on public.profiles for select
using (exists (
  select 1 from public.class_members cm
  join public.classes c on c.id = cm.class_id
  where cm.student_id = profiles.id and c.teacher_id = auth.uid()
));

-- Teacher can inspect attempts made by students in classes they own.
create policy "teacher reads attempts in own classes" on public.mission_attempts for select
using (exists (
  select 1 from public.class_members cm
  join public.classes c on c.id = cm.class_id
  where cm.student_id = mission_attempts.student_id and c.teacher_id = auth.uid()
));

-- Teacher can inspect progress only for students in their own classes.
create policy "teacher reads progress in own classes" on public.student_progress for select
using (exists (
  select 1 from public.class_members cm
  join public.classes c on c.id = cm.class_id
  where cm.student_id = student_progress.student_id and c.teacher_id = auth.uid()
));

-- Teacher can see memberships in their own classes; student can see own membership.
-- Existing policy from migration 001 already enforces this.

-- Storage bucket for teacher-provided human audio. Private bucket; signed URLs are preferred.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('lesson-audio','lesson-audio',false,20971520,array['audio/mpeg','audio/mp3','audio/wav','audio/ogg','audio/mp4'])
on conflict (id) do nothing;

create policy "teachers upload lesson audio" on storage.objects for insert to authenticated
with check (
  bucket_id = 'lesson-audio'
  and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin'))
);
create policy "teachers update lesson audio" on storage.objects for update to authenticated
using (bucket_id = 'lesson-audio' and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')))
with check (bucket_id = 'lesson-audio' and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')));
create policy "approved audio readable by authenticated" on storage.objects for select to authenticated
using (bucket_id = 'lesson-audio' and exists (
  select 1 from public.audio_assets a
  where a.storage_path = name and a.approved = true
));

create policy "teachers review audio assets" on public.audio_assets for update
using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')))
with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')));
create policy "teachers read uploaded audio assets" on public.audio_assets for select
using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('teacher','admin')));
