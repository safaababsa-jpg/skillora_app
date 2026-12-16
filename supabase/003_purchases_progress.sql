-- Skillora | الخطوة 13-أ: المشتريات وتقدم الطالب
-- شغّليه بعد 001 و002: SQL Editor > New query > Run

-- 1) الجداول
create table if not exists public.purchases (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  course_id  uuid not null references public.courses (id) on delete cascade,
  amount     integer not null check (amount >= 0),
  method     text not null default 'simulated',
  created_at timestamptz not null default now(),
  unique (user_id, course_id)
);
create index if not exists purchases_course_idx on public.purchases (course_id);

create table if not exists public.lesson_progress (
  user_id      uuid not null references public.profiles (id) on delete cascade,
  lesson_id    uuid not null references public.lessons (id) on delete cascade,
  course_id    uuid not null references public.courses (id) on delete cascade,
  completed_at timestamptz not null default now(),
  primary key (user_id, lesson_id)
);
create index if not exists lesson_progress_course_idx on public.lesson_progress (user_id, course_id);

alter table public.purchases       enable row level security;
alter table public.lesson_progress enable row level security;

-- 2) المشتريات: يراها صاحبها وأستاذ الدورة. الكتابة فقط عبر الدالة purchase_course
drop policy if exists purchases_select on public.purchases;
create policy purchases_select on public.purchases
  for select to authenticated
  using (
    user_id = auth.uid()
    or exists (
      select 1 from public.courses c
      where c.id = purchases.course_id and c.teacher_id = auth.uid()
    )
  );
revoke insert, update, delete on public.purchases from anon, authenticated;

-- 3) التقدم: الطالب يسجّل ويرى تقدمه فقط، وفي دورة اشتراها ودرس يتبع هذه الدورة
drop policy if exists progress_select on public.lesson_progress;
create policy progress_select on public.lesson_progress
  for select to authenticated
  using (user_id = auth.uid());

drop policy if exists progress_insert on public.lesson_progress;
create policy progress_insert on public.lesson_progress
  for insert to authenticated
  with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.purchases p
      where p.user_id = auth.uid() and p.course_id = lesson_progress.course_id
    )
    and exists (
      select 1 from public.lessons l
      where l.id = lesson_progress.lesson_id and l.course_id = lesson_progress.course_id
    )
  );

drop policy if exists progress_delete on public.lesson_progress;
create policy progress_delete on public.lesson_progress
  for delete to authenticated
  using (user_id = auth.uid());
revoke update on public.lesson_progress from anon, authenticated;

-- 4) المشتريات: دالة تسجّل الشراء بسعر الدورة الحقيقي (محاكاة الدفع حالياً)
-- عند ربط بوابة الدفع تُستدعى هذه العملية من السيرفر بعد تأكيد الدفع فقط
create or replace function public.purchase_course(p_course uuid, p_method text default 'simulated')
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_price   integer;
  v_teacher uuid;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  select price, teacher_id into v_price, v_teacher
  from public.courses
  where id = p_course and published;

  if not found then
    raise exception 'course not available';
  end if;
  if v_teacher = auth.uid() then
    raise exception 'cannot buy own course';
  end if;

  insert into public.purchases (user_id, course_id, amount, method)
  values (auth.uid(), p_course, v_price, coalesce(p_method, 'simulated'))
  on conflict (user_id, course_id) do nothing;
end;
$$;

revoke all on function public.purchase_course(uuid, text) from public, anon;
grant execute on function public.purchase_course(uuid, text) to authenticated;

-- 5) عدّاد الطلاب يزيد تلقائياً مع كل شراء جديد
create or replace function public.bump_students()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.courses set students_count = students_count + 1 where id = new.course_id;
  return new;
end;
$$;

drop trigger if exists purchases_after_insert on public.purchases;
create trigger purchases_after_insert
  after insert on public.purchases
  for each row execute function public.bump_students();

notify pgrst, 'reload schema';