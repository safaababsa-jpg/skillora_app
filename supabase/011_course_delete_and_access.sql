-- Skillora | الخطوة 16-ج: حذف الدورة، وبقاء وصول المشترين بعد إلغاء النشر
-- شغّليه بعد 010: SQL Editor > New query > Run
--
-- ماذا يفعل:
--   1) المشتري يبقى يرى دورته ودروسها وملفاتها حتى لو ألغى الأستاذ نشرها
--   2) السيرفر يمنع حذف أي دورة لها مشتركون (حتى لو تجاوز أحدٌ التطبيق)

-- 1) دالة: هل اشترى المستخدم الحالي هذه الدورة؟
-- security definer لتفادي تكرار السياسات بين courses و purchases
create or replace function public.has_purchased(p_course uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.purchases
    where user_id = auth.uid() and course_id = p_course
  )
$$;
grant execute on function public.has_purchased(uuid) to anon, authenticated;

-- 2) رؤية الدورة: منشورة، أو لصاحبها، أو لمن اشتراها
drop policy if exists courses_select on public.courses;
create policy courses_select on public.courses
  for select to anon, authenticated
  using (published or teacher_id = auth.uid() or public.has_purchased(id));

drop policy if exists chapters_select on public.chapters;
create policy chapters_select on public.chapters
  for select to anon, authenticated
  using (exists (
    select 1 from public.courses c
    where c.id = chapters.course_id
      and (c.published or c.teacher_id = auth.uid() or public.has_purchased(c.id))
  ));

drop policy if exists lessons_select on public.lessons;
create policy lessons_select on public.lessons
  for select to anon, authenticated
  using (exists (
    select 1 from public.courses c
    where c.id = lessons.course_id
      and (c.published or c.teacher_id = auth.uid() or public.has_purchased(c.id))
  ));

-- 3) الملفات الخاصة: المشتري يبقى يفتحها، والدرس المجاني يتطلب دورة منشورة
drop policy if exists lesson_files_select on storage.objects;
create policy lesson_files_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'lesson-files'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1
        from public.lessons l
        join public.courses c on c.id = l.course_id
        where l.file_path = name
          and ((c.published and l.is_free) or public.has_purchased(c.id))
      )
    )
  );

drop policy if exists lesson_videos_select on storage.objects;
create policy lesson_videos_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'lesson-videos'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1
        from public.lessons l
        join public.courses c on c.id = l.course_id
        where l.file_path = name
          and l.type = 'video'
          and ((c.published and l.is_free) or public.has_purchased(c.id))
      )
    )
  );

-- 4) منع حذف دورة لها مشتركون (وإلا ستُحذف سجلات مشترياتهم بالتتالي)
create or replace function public.courses_guard_delete()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if exists (select 1 from public.purchases where course_id = old.id) then
    raise exception 'course has buyers';
  end if;
  return old;
end;
$$;

drop trigger if exists courses_no_delete_with_buyers on public.courses;
create trigger courses_no_delete_with_buyers
  before delete on public.courses
  for each row execute function public.courses_guard_delete();

notify pgrst, 'reload schema';