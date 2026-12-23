-- Skillora | الخطوة 15-ج: فيديو الدروس (مخزن خاص)
-- شغّليه بعد 008: SQL Editor > New query > Run
--
-- ملاحظة الحجم: في الخطة المجانية الحد الأقصى للملف الواحد 50 ميغا (حسب علمي،
-- تأكدي من Storage > Settings). لرفع فيديو أكبر:
--   1) رقّي المشروع إلى Pro ثم ارفعي "Global file size limit" في Storage > Settings
--   2) شغّلي: update storage.buckets set file_size_limit = 524288000 where id = 'lesson-videos';
--   3) غيّري StorageRepository.maxVideoBytes في التطبيق إلى نفس القيمة

-- 1) مخزن خاص للفيديو: MP4 و WEBM فقط
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('lesson-videos', 'lesson-videos', false, 52428800, array['video/mp4', 'video/webm'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 2) الرفع: الأستاذ داخل مجلده فقط
drop policy if exists lesson_videos_insert on storage.objects;
create policy lesson_videos_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'lesson-videos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and coalesce(public.my_role(), '') = 'teacher'
  );

-- 3) المشاهدة (وإنشاء الرابط المؤقت): صاحب الفيديو، أو من اشترى الدورة،
--    أو درس مجاني في دورة منشورة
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

drop policy if exists lesson_videos_delete on storage.objects;
create policy lesson_videos_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'lesson-videos' and (storage.foldername(name))[1] = auth.uid()::text);

notify pgrst, 'reload schema';