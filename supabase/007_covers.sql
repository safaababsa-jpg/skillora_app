-- Skillora | الخطوة 15-أ: صور غلاف الدورات (Supabase Storage)
-- شغّليه بعد 006: SQL Editor > New query > Run

-- 1) عمود رابط الغلاف في الدورات
alter table public.courses add column if not exists cover_url text;

alter table public.courses drop constraint if exists courses_cover_url_check;
alter table public.courses add constraint courses_cover_url_check
  check (cover_url is null or cover_url like '%/storage/v1/object/public/covers/%');

grant insert (cover_url) on public.courses to authenticated;
grant update (cover_url) on public.courses to authenticated;

-- 2) مخزن الأغلفة: عام للقراءة، 5 ميغا كحد أقصى، صور فقط
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('covers', 'covers', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 3) صلاحيات الرفع: الأستاذ يكتب داخل مجلده فقط (اسم المجلد = معرّفه)
drop policy if exists covers_insert on storage.objects;
create policy covers_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = auth.uid()::text
    and coalesce(public.my_role(), '') = 'teacher'
  );

drop policy if exists covers_select_own on storage.objects;
create policy covers_select_own on storage.objects
  for select to authenticated
  using (bucket_id = 'covers' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists covers_update_own on storage.objects;
create policy covers_update_own on storage.objects
  for update to authenticated
  using (bucket_id = 'covers' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'covers' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists covers_delete_own on storage.objects;
create policy covers_delete_own on storage.objects
  for delete to authenticated
  using (bucket_id = 'covers' and (storage.foldername(name))[1] = auth.uid()::text);

-- 4) دالة إنشاء الدورة تقبل الآن رابط الغلاف (نسخة محدّثة من 002)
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
begin
  -- الغلاف يجب أن يكون من مجلد الأستاذ نفسه في مخزن covers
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

notify pgrst, 'reload schema';