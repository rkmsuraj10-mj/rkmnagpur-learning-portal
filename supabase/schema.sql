-- RKM Nagpur Learning Portal. Run once in Supabase SQL Editor.
-- Only the trusted account with app_metadata.role = 'admin' can read results/manage questions.
-- Public question RPC omits correct_option.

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
drop policy if exists "Students may submit exam results" on public.exam_results;
create policy "Students may submit exam results" on public.exam_results for insert to anon,authenticated with check(char_length(trim(student_name)) between 2 and 120 and category in ('ramakrishna','vivekananda','saradadevi') and total_questions between 1 and 200 and correct_answers between 0 and total_questions and percentage between 0 and 100);
drop policy if exists "Only portal admin reads exam results" on public.exam_results;
create policy "Only portal admin reads exam results" on public.exam_results for select to authenticated using(public.is_portal_admin());
create or replace function public.get_active_questions(p_category text)
returns table(id uuid,category text,question_text text,options jsonb,difficulty text)
language sql stable security definer set search_path=public as $$
 select q.id,q.category,q.question_text,q.options,q.difficulty from public.questions q
 where q.category=p_category and q.is_active=true and p_category in ('ramakrishna','vivekananda','saradadevi')
 order by q.created_at asc;
$$;
revoke all on function public.get_active_questions(text) from public;
grant execute on function public.get_active_questions(text) to anon,authenticated;
grant usage on schema public to anon,authenticated;
grant insert on public.exam_results to anon,authenticated;
grant select,insert,update,delete on public.questions to authenticated;
grant select on public.exam_results to authenticated;

-- Create exactly one Auth user in Supabase Dashboard, then assign trusted app_metadata
-- role = "admin" through the dashboard or trusted server-side Admin API.
-- Never assign the admin role from browser code or user-editable user_metadata.
