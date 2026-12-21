-- Skillora | الخطوة 14-أ: إحصائيات الأستاذ وقائمة طلابه
-- شغّليه بعد 003: SQL Editor > New query > Run

-- 1) ملخص المبيعات: الإجمالي وعدد الطلاب والمبيعات اليومية لآخر 30 يوماً
-- يرى الأستاذ مبيعات دوراته فقط (auth.uid())
create or replace function public.teacher_dashboard()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  with mine as (
    select p.amount, p.created_at, p.user_id
    from public.purchases p
    join public.courses c on c.id = p.course_id
    where c.teacher_id = auth.uid()
  ),
  days as (
    select generate_series(current_date - 29, current_date, interval '1 day')::date as d
  )
  select jsonb_build_object(
    'total_gross', coalesce((select sum(amount) from mine), 0),
    'students',    (select count(distinct user_id) from mine),
    'daily', (
      select jsonb_agg(
        coalesce((select sum(m.amount) from mine m where m.created_at::date = days.d), 0)
        order by days.d
      )
      from days
    )
  );
$$;

-- 2) قائمة طلاب الأستاذ مع تقدم كل طالب (الاسم فقط، بدون بريد أو هاتف)
create or replace function public.teacher_students()
returns table (
  student_name text,
  course_id    uuid,
  course_title text,
  progress     integer,
  purchased_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select
    coalesce(nullif(pr.full_name, ''), '-'),
    c.id,
    c.title,
    case when t.total = 0 then 0
         else least(100, (dn.n * 100 / t.total))::integer end,
    p.created_at
  from public.purchases p
  join public.courses c
    on c.id = p.course_id and c.teacher_id = auth.uid()
  left join public.profiles pr on pr.id = p.user_id
  cross join lateral (
    select count(*) as total from public.lessons l where l.course_id = c.id
  ) t
  cross join lateral (
    select count(*) as n from public.lesson_progress lp
    where lp.user_id = p.user_id and lp.course_id = c.id
  ) dn
  order by p.created_at desc;
$$;

revoke all on function public.teacher_dashboard() from public, anon;
revoke all on function public.teacher_students() from public, anon;
grant execute on function public.teacher_dashboard() to authenticated;
grant execute on function public.teacher_students() to authenticated;

notify pgrst, 'reload schema';