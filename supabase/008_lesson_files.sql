-- Skillora | الخطوة 15-ب: ملفات PDF للدروس (مخزن خاص)
-- شغّليه بعد 007: SQL Editor > New query > Run

-- 1) عمود مسار الملف في الدروس
alter table public.lessons add column if not exists file_path text;

-- 2) مخزن خاص: ليس له رابط عام، ويقبل PDF فقط حتى 50 ميغا
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('lesson-files', 'lesson-files', false, 52428800, array['application/pdf'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 3) الرفع: الأستاذ داخل مجلده فقط
drop policy if exists lesson_files_insert on storage.objects;
create policy lesson_files_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'lesson-files'
    and (storage.foldername(name))[1] = auth.uid()::text
    and coalesce(public.my_role(), '') = 'teacher'
  );

-- 4) القراءة (وإنشاء الرابط المؤقت): صاحب الملف، أو من اشترى الدورة،
--    أو درس مجاني في دورة منشورة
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
          and c.published
          and (
            l.is_free
            or exists (
              select 1 from public.purchases p
              where p.user_id = auth.uid() and p.course_id = l.course_id
            )
          )
      )
    )
  );

drop policy if exists lesson_files_delete on storage.objects;
create policy lesson_files_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'lesson-files' and (storage.foldername(name))[1] = auth.uid()::text);

-- 5) إنشاء الدورة (نسخة محدّثة من 007) تقبل مسار ملف كل درس
create or replace function public.create_course(p jsonb)
returns uuid
language plpgsql
security invoker
set search_path = public
as $$
declare
  cid     uuid;
  chid    uuid;
  ch      jsonb;
  ls      jsonb;
  i       integer := 0;
  j       integer;
  v_cover text := nullif(p ->> 'cover_url', '');
  v_file  text;
begin
  if v_cover is not null
     and v_cover not like ('%/storage/v1/object/public/covers/' || auth.uid()::text || '/%') then
    raise exception 'invalid cover';
  end if;

  insert into public.courses
    (teacher_id, teacher_name, title, description, category_id, price, hours, published, cover_url)
  values (
    auth.uid(),
    coalesce((select full_name from public.profiles where id = auth.uid()), ''),
    p ->> 'title',
    coalesce(p ->> 'description', ''),
    p ->> 'category_id',
    coalesce((p ->> 'price')::integer, 0),
    coalesce((p ->> 'hours')::integer, 1),
    coalesce((p ->> 'published')::boolean, false),
    v_cover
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

      -- ملف الدرس يجب أن يكون من مجلد الأستاذ نفسه
      v_file := nullif(ls ->> 'file_path', '');
      if v_file is not null and v_file not like (auth.uid()::text || '/%') then
        raise exception 'invalid file';
      end if;

      insert into public.lessons
        (chapter_id, course_id, title, type, minutes, is_free, position, file_path)
      values (
        chid,
        cid,
        ls ->> 'title',
        coalesce(ls ->> 'type', 'video'),
        coalesce((ls ->> 'minutes')::integer, 0),
        coalesce((ls ->> 'free')::boolean, false),
        j,
        v_file
      );
    end loop;
  end loop;

  return cid;
end;
$$;

revoke all on function public.create_course(jsonb) from public, anon;
grant execute on function public.create_course(jsonb) to authenticated;

notify pgrst, 'reload schema';