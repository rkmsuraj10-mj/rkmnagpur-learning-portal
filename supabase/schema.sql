-- RKM Nagpur Learning Portal. Run once in Supabase SQL Editor.
-- Student scores are calculated in this database, not trusted from the browser.
-- Only the trusted account with app_metadata.role = 'admin' can read results/manage questions.
create extension if not exists pgcrypto;
create table if not exists public.questions (
 id uuid primary key default gen_random_uuid(),
 category text not null check(category in ('ramakrishna','vivekananda','saradadevi')),
 question_text text not null check(char_length(trim(question_text)) between 5 and 2000),
 options jsonb not null check(jsonb_typeof(options)='object' and options ?& array['A','B','C','D'] and jsonb_typeof(options->'A')='string' and jsonb_typeof(options->'B')='string' and jsonb_typeof(options->'C')='string' and jsonb_typeof(options->'D')='string'),
 correct_option text not null check(correct_option in ('A','B','C','D')),
 difficulty text not null default 'medium' check(difficulty in ('easy','medium','hard')),
 is_active boolean not null default true,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.exam_results (
 id uuid primary key default gen_random_uuid(),
 student_name text not null check(char_length(trim(student_name)) between 2 and 120),
 category text not null check(category in ('ramakrishna','vivekananda','saradadevi')),
 total_questions integer not null check(total_questions between 1 and 200),
 correct_answers integer not null check(correct_answers between 0 and total_questions),
 percentage numeric(5,2) not null check(percentage between 0 and 100),
 answers jsonb not null default '{}'::jsonb,
 submitted_at timestamptz not null default now()
);
create index if not exists questions_category_active_idx on public.questions(category,is_active);
create index if not exists exam_results_submitted_at_idx on public.exam_results(submitted_at desc);
create index if not exists exam_results_category_idx on public.exam_results(category);
create or replace function public.is_portal_admin() returns boolean language sql stable as $$
 select coalesce((auth.jwt()->'app_metadata'->>'role')='admin',false);
$$;
alter table public.questions enable row level security;
alter table public.exam_results enable row level security;
drop policy if exists "Only portal admin reads questions" on public.questions;
create policy "Only portal admin reads questions" on public.questions for select to authenticated using(public.is_portal_admin());
drop policy if exists "Only portal admin inserts questions" on public.questions;
create policy "Only portal admin inserts questions" on public.questions for insert to authenticated with check(public.is_portal_admin());
drop policy if exists "Only portal admin updates questions" on public.questions;
create policy "Only portal admin updates questions" on public.questions for update to authenticated using(public.is_portal_admin()) with check(public.is_portal_admin());
drop policy if exists "Only portal admin deletes questions" on public.questions;
create policy "Only portal admin deletes questions" on public.questions for delete to authenticated using(public.is_portal_admin());
drop policy if exists "Only portal admin reads exam results" on public.exam_results;
create policy "Only portal admin reads exam results" on public.exam_results for select to authenticated using(public.is_portal_admin());

-- Public exam client receives no correct answers.
create or replace function public.get_active_questions(p_category text)
returns table(id uuid,category text,question_text text,options jsonb,difficulty text)
language sql stable security definer set search_path=public as $$
 select q.id,q.category,q.question_text,q.options,q.difficulty from public.questions q
 where q.category=p_category and q.is_active=true and p_category in ('ramakrishna','vivekananda','saradadevi')
 order by q.created_at asc;
$$;
revoke all on function public.get_active_questions(text) from public;
grant execute on function public.get_active_questions(text) to anon,authenticated;

-- Score the attempt against the private answer key and save it atomically.
-- Input answers format: {"question-uuid":"A","another-question-uuid":"C"}
create or replace function public.submit_exam_result(p_student_name text,p_category text,p_answers jsonb)
returns jsonb
language plpgsql security definer set search_path=public as $$
declare
 v_total integer;
 v_correct integer;
 v_result_id uuid;
 v_review jsonb;
 v_pct numeric(5,2);
begin
 if p_student_name is null or char_length(trim(p_student_name)) not between 2 and 120 then
   raise exception 'Please enter a valid student name.';
 end if;
 if p_category not in ('ramakrishna','vivekananda','saradadevi') then
   raise exception 'Invalid examination category.';
 end if;
 if p_answers is null or jsonb_typeof(p_answers)<>'object' then
   raise exception 'Invalid answer submission.';
 end if;
 select count(*) into v_total from public.questions q
 where q.category=p_category and q.is_active=true;
 if v_total<1 then raise exception 'No active questions are available for this category.'; end if;
 if v_total>200 then raise exception 'Question limit exceeded.'; end if;
 select count(*) into v_correct
 from public.questions q
 where q.category=p_category and q.is_active=true
 and p_answers->>q.id::text=q.correct_option;
 select coalesce(jsonb_agg(jsonb_build_object(
   'id',q.id,'question_text',q.question_text,'options',q.options,
   'correct_option',q.correct_option,'selected_option',p_answers->>q.id::text,
   'is_correct',(p_answers->>q.id::text=q.correct_option)
 ) order by q.created_at asc),'[]'::jsonb) into v_review
 from public.questions q where q.category=p_category and q.is_active=true;
 v_pct=round((v_correct::numeric/v_total::numeric)*100,2);
 insert into public.exam_results(student_name,category,total_questions,correct_answers,percentage,answers)
 values(trim(p_student_name),p_category,v_total,v_correct,v_pct,p_answers)
 returning id into v_result_id;
 return jsonb_build_object('result_id',v_result_id,'total_questions',v_total,'correct_answers',v_correct,'wrong_answers',v_total-v_correct,'percentage',v_pct,'review',v_review);
end;
$$;
revoke all on function public.submit_exam_result(text,text,jsonb) from public;
grant execute on function public.submit_exam_result(text,text,jsonb) to anon,authenticated;

grant usage on schema public to anon,authenticated;
grant select,insert,update,delete on public.questions to authenticated;
grant select on public.exam_results to authenticated;
-- Deliberately no direct INSERT/UPDATE/DELETE grant on exam_results.
-- Create one Auth user and assign trusted app_metadata role = "admin" using dashboard
-- or server-side Admin API. Never assign admin privileges from browser/user_metadata.
