-- Skillora | الخطوة 13-ب: التقييمات
-- شغّليه بعد 003_purchases_progress.sql: SQL Editor > New query > Run

create table if not exists public.reviews (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  course_id  uuid not null references public.courses (id) on delete cascade,
  stars      integer not null check (stars between 1 and 5),
  comment    text not null default '' check (char_length(comment) <= 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, course_id)
);
create index if not exists reviews_course_idx on public.reviews (course_id);

alter table public.reviews enable row level security;

-- 1) التقييمات: تُقرأ مع الدورات المنشورة، والكتابة فقط عبر submit_review
drop policy if exists reviews_select on public.reviews;
create policy reviews_select on public.reviews
  for select to anon, authenticated
  using (
    user_id = auth.uid()
    or exists (
      select 1 from public.courses c
      where c.id = reviews.course_id and c.published
    )
  );
revoke insert, update, delete on public.reviews from anon, authenticated;

-- 2) التقييم: للمشتري فقط، تقييم واحد لكل دورة (يمكن تعديله)
create or replace function public.submit_review(p_course uuid, p_stars integer, p_comment text default '')
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;
  if not exists (
    select 1 from public.purchases
    where user_id = auth.uid() and course_id = p_course
  ) then
    raise exception 'purchase required';
  end if;

  insert into public.reviews (user_id, course_id, stars, comment)
  values (auth.uid(), p_course, p_stars, coalesce(left(p_comment, 300), ''))
  on conflict (user_id, course_id)
  do update set stars = excluded.stars, comment = excluded.comment, updated_at = now();
end;
$$;

revoke all on function public.submit_review(uuid, integer, text) from public, anon;
grant execute on function public.submit_review(uuid, integer, text) to authenticated;

-- 3) متوسط التقييم وعدد التقييمات يُحسبان تلقائياً
create or replace function public.refresh_course_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  cid uuid := coalesce(new.course_id, old.course_id);
begin
  update public.courses c
  set rating = coalesce((select round(avg(r.stars), 1) from public.reviews r where r.course_id = cid), 0),
      reviews_count = (select count(*) from public.reviews r where r.course_id = cid)
  where c.id = cid;
  return null;
end;
$$;

drop trigger if exists reviews_after_change on public.reviews;
create trigger reviews_after_change
  after insert or update or delete on public.reviews
  for each row execute function public.refresh_course_rating();

notify pgrst, 'reload schema';