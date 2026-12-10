-- Server-side scoring: clients submit selected options, never the score or XP.
-- Run after migrations 001-003.
drop policy if exists "student inserts own attempts" on public.mission_attempts;
drop policy if exists "student updates own progress" on public.student_progress;
drop policy if exists "student manages own review" on public.review_items;
create policy "student reads own review items" on public.review_items for select using (student_id = auth.uid());
create policy "student reads assigned missions" on public.teacher_assignments for select
using (exists (select 1 from public.class_members cm where cm.class_id = teacher_assignments.class_id and cm.student_id = auth.uid()));

create or replace function public.submit_mission_attempt(p_mission_id text, p_answers jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_mission public.missions%rowtype;
  v_question jsonb;
  v_answer jsonb;
  v_total integer := 0;
  v_correct integer := 0;
  v_score integer := 0;
  v_xp integer := 0;
  v_passed boolean := false;
  v_world text;
  v_grade smallint;
  v_previous_xp integer := 0;
  v_previous_coins integer := 0;
  v_previous_stars integer := 0;
  v_unlocked smallint := 1;
  v_recorded_answers jsonb := '[]'::jsonb;
  v_selected text;
  v_is_correct boolean;
begin
  if v_uid is null then raise exception 'Authentication required'; end if;
  select * into v_mission from public.missions where id = p_mission_id and publication_status = 'published';
  if v_mission.id is null then raise exception 'Mission is not published'; end if;
  if jsonb_typeof(p_answers) <> 'array' then raise exception 'Answers must be an array'; end if;
  if v_mission.mission_number > 1 and not exists (select 1 from public.missions prev join public.mission_attempts att on att.mission_id=prev.id and att.student_id=v_uid and att.score>=70 where prev.world_id=v_mission.world_id and prev.grade=v_mission.grade and prev.mission_number=v_mission.mission_number-1) then raise exception 'Selesaikan misi sebelumnya dengan nilai minimal 70'; end if;
  for v_question in select value from jsonb_array_elements(v_mission.content->'questions') loop
    v_total := v_total + 1;
    select value into v_answer from jsonb_array_elements(p_answers) where value->>'question_id' = v_question->>'id' limit 1;
    v_selected := case when v_answer is null then null else v_answer->>'selected' end;
    v_is_correct := v_selected is not null and v_selected = v_question->>'answer';
    v_recorded_answers := v_recorded_answers || jsonb_build_array(jsonb_build_object('question_id',v_question->>'id','selected',v_selected,'correct',v_is_correct));
    if v_is_correct then
      v_correct := v_correct + 1;
    else
      insert into public.review_items(student_id,mission_id,item_key,item_content)
      values (v_uid,v_mission.id,v_mission.id||'-'||(v_question->>'id'),jsonb_build_object(
        'arabic',v_question->>'arabic','prompt',v_question->>'prompt','explanation',v_question->>'explanation',
        'options',v_question->'options','answer',v_question->>'answer'))
      on conflict (student_id,item_key) do update set review_count = public.review_items.review_count + 1, last_seen_at = now();
    end if;
    v_answer := null;
  end loop;
  if v_total = 0 then raise exception 'Mission has no questions'; end if;
  v_score := round((v_correct::numeric / v_total::numeric) * 100)::integer;
  v_passed := v_score >= 70;
  v_xp := case when v_passed then 100 else 25 end;
  v_world := v_mission.world_id;
  v_grade := v_mission.grade;
  insert into public.mission_attempts(student_id,mission_id,score,xp_earned,answers)
  values (v_uid,v_mission.id,v_score,v_xp,v_recorded_answers);
  select coalesce(xp,0),coalesce(coins,0),coalesce(stars,0),coalesce(unlocked_mission,1)
  into v_previous_xp,v_previous_coins,v_previous_stars,v_unlocked
  from public.student_progress where student_id=v_uid and world_id=v_world and grade=v_grade;
  v_previous_xp := coalesce(v_previous_xp,0);
  v_previous_coins := coalesce(v_previous_coins,0);
  v_previous_stars := coalesce(v_previous_stars,0);
  v_unlocked := coalesce(v_unlocked,1);
  insert into public.student_progress(student_id,world_id,grade,xp,coins,stars,unlocked_mission,updated_at)
  values (v_uid,v_world,v_grade,v_previous_xp+v_xp,v_previous_coins+20,v_previous_stars+case when v_passed then 1 else 0 end,
    case when v_passed then least(6,greatest(v_unlocked,v_mission.mission_number+1)) else v_unlocked end,now())
  on conflict(student_id,world_id,grade) do update set xp=excluded.xp,coins=excluded.coins,stars=excluded.stars,unlocked_mission=excluded.unlocked_mission,updated_at=now();
  return jsonb_build_object('score',v_score,'xp',v_xp,'coins',20,'stars',case when v_passed then 1 else 0 end,'passed',v_passed,'correct',v_correct,'total',v_total);
end;
$$;
revoke all on function public.submit_mission_attempt(text,jsonb) from public;
grant execute on function public.submit_mission_attempt(text,jsonb) to authenticated;
create policy "student deletes own review items" on public.review_items for delete using (student_id = auth.uid());
