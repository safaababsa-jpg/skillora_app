-- Skillora | الخطوة 16-ب: حماية سلامة الدروس عند الإضافة والتعديل
-- شغّليه بعد 009: SQL Editor > New query > Run
--
-- بعد هذا الملف يستطيع الأستاذ إضافة وتعديل دروس دورته مباشرة، لكن السيرفر يتأكد من:
--   1) أن الفصل يتبع نفس الدورة
--   2) أن مسار الملف داخل مجلد الأستاذ صاحب الدورة (فلا يشير لملف أستاذ آخر)

create or replace function public.lessons_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_teacher        uuid;
  v_chapter_course uuid;
begin
  select teacher_id into v_teacher
  from public.courses
  where id = new.course_id;

  select course_id into v_chapter_course
  from public.chapters
  where id = new.chapter_id;

  if v_teacher is null or v_chapter_course is distinct from new.course_id then
    raise exception 'invalid lesson';
  end if;

  if new.file_path is not null
     and new.file_path not like (v_teacher::text || '/%') then
    raise exception 'invalid file';
  end if;

  return new;
end;
$$;

drop trigger if exists lessons_guard_trg on public.lessons;
create trigger lessons_guard_trg
  before insert or update on public.lessons
  for each row execute function public.lessons_guard();

notify pgrst, 'reload schema';