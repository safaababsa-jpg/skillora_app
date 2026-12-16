-- Skillora | الخطوة 12: الدورات والفصول والدروس
-- شغّليه بعد 001_auth_profiles.sql: SQL Editor > New query > Run

-- 1) الجداول
create table if not exists public.courses (
  id             uuid primary key default gen_random_uuid(),
  teacher_id     uuid not null references public.profiles (id) on delete cascade,
  teacher_name   text not null default '',
  title          text not null check (char_length(title) between 1 and 150),
  description    text not null default '',
  category_id    text not null,
  price          integer not null default 0 check (price >= 0),
  old_price      integer check (old_price is null or old_price >= 0),
  hours          integer not null default 1 check (hours >= 0),
  rating         numeric(2, 1) not null default 0,
  reviews_count  integer not null default 0,
  students_count integer not null default 0,
  published      boolean not null default false,
  created_at     timestamptz not null default now()
);
create index if not exists courses_teacher_idx on public.courses (teacher_id);
create index if not exists courses_published_idx on public.courses (published, created_at desc);

create table if not exists public.chapters (
  id        uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses (id) on delete cascade,
  title     text not null,
  position  integer not null default 0
);
create index if not exists chapters_course_idx on public.chapters (course_id);

create table if not exists public.lessons (
  id         uuid primary key default gen_random_uuid(),
  chapter_id uuid not null references public.chapters (id) on delete cascade,
  course_id  uuid not null references public.courses (id) on delete cascade,
  title      text not null,
  type       text not null default 'video' check (type in ('video', 'pdf', 'live')),
  minutes    integer not null default 0 check (minutes >= 0),
  is_free    boolean not null default false,
  position   integer not null default 0
);
create index if not exists lessons_chapter_idx on public.lessons (chapter_id);
create index if not exists lessons_course_idx on public.lessons (course_id);

-- 2) الأمان (RLS)
alter table public.courses  enable row level security;
alter table public.chapters enable row level security;
alter table public.lessons  enable row level security;

-- الدورات: المنشورة للجميع، والمسودات لصاحبها فقط
drop policy if exists courses_select on public.courses;
create policy courses_select on public.courses
  for select to anon, authenticated
  using (published or teacher_id = auth.uid());

-- ينشئ دورة الأستاذ فقط، وباسمه هو
drop policy if exists courses_insert on public.courses;
create policy courses_insert on public.courses
  for insert to authenticated
  with check (teacher_id = auth.uid() and public.my_role() = 'teacher');

drop policy if exists courses_update on public.courses;
create policy courses_update on public.courses
  for update to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());

drop policy if exists courses_delete on public.courses;
create policy courses_delete on public.courses
  for delete to authenticated
  using (teacher_id = auth.uid());

-- الأستاذ لا يستطيع كتابة التقييم وعدد الطلاب بنفسه (تُحسب من السيرفر لاحقاً)
revoke insert, update on public.courses from anon, authenticated;
grant insert (teacher_id, teacher_name, title, description, category_id, price, old_price, hours, published)
  on public.courses to authenticated;
grant update (title, description, category_id, price, old_price, hours, published)
  on public.courses to authenticated;

-- الفصول: تُرى مع الدورة المنشورة، وتُعدَّل من صاحب الدورة فقط
drop policy if exists chapters_select on public.chapters;
create policy chapters_select on public.chapters
  for select to anon, authenticated
  using (exists (
    select 1 from public.courses c
    where c.id = chapters.course_id and (c.published or c.teacher_id = auth.uid())
  ));

drop policy if exists chapters_write on public.chapters;
create policy chapters_write on public.chapters
  for all to authenticated
  using (exists (
    select 1 from public.courses c
    where c.id = chapters.course_id and c.teacher_id = auth.uid()
  ))
  with check (exists (
    select 1 from public.courses c
    where c.id = chapters.course_id and c.teacher_id = auth.uid()
  ));

-- الدروس: نفس القاعدة
drop policy if exists lessons_select on public.lessons;
create policy lessons_select on public.lessons
  for select to anon, authenticated
  using (exists (
    select 1 from public.courses c
    where c.id = lessons.course_id and (c.published or c.teacher_id = auth.uid())
  ));

drop policy if exists lessons_write on public.lessons;
create policy lessons_write on public.lessons
  for all to authenticated
  using (exists (
    select 1 from public.courses c
    where c.id = lessons.course_id and c.teacher_id = auth.uid()
  ))
  with check (exists (
    select 1 from public.courses c
    where c.id = lessons.course_id and c.teacher_id = auth.uid()
  ));

-- 3) إنشاء دورة كاملة (فصول + دروس) في عملية واحدة: تنجح كلها أو تفشل كلها
-- security invoker: تطبَّق عليها سياسات الأمان أعلاه
create or replace function public.create_course(p jsonb)
returns uuid
language plpgsql
security invoker
set search_path = public
as $$
declare
  cid  uuid;
  chid uuid;
  ch   jsonb;
  ls   jsonb;
  i    integer := 0;
  j    integer;
begin
  insert into public.courses
    (teacher_id, teacher_name, title, description, category_id, price, hours, published)
  values (
    auth.uid(),
    coalesce((select full_name from public.profiles where id = auth.uid()), ''),
    p ->> 'title',
    coalesce(p ->> 'description', ''),
    p ->> 'category_id',
    coalesce((p ->> 'price')::integer, 0),
    coalesce((p ->> 'hours')::integer, 1),
    coalesce((p ->> 'published')::boolean, false)
  )
  returning id into cid;

  for ch in
    select value from jsonb_array_elements(coalesce(p -> 'chapters', '[]'::jsonb))
  loop
    i := i + 1;
    insert into public.chapters (course_id, title, position)
    values (cid, ch ->> 'title', i)
    returning id into chid;

    j := 0;
    for ls in
      select value from jsonb_array_elements(coalesce(ch -> 'lessons', '[]'::jsonb))
    loop
      j := j + 1;
      insert into public.lessons (chapter_id, course_id, title, type, minutes, is_free, position)
      values (
        chid,
        cid,
        ls ->> 'title',
        coalesce(ls ->> 'type', 'video'),
        coalesce((ls ->> 'minutes')::integer, 0),
        coalesce((ls ->> 'free')::boolean, false),
        j
      );
    end loop;
  end loop;

  return cid;
end;
$$;

revoke all on function public.create_course(jsonb) from public, anon;
grant execute on function public.create_course(jsonb) to authenticated;