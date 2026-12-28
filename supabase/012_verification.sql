-- Skillora | الخطوة 17-أ: توثيق الأستاذ الحقيقي
-- شغّليه بعد 011: SQL Editor > New query > Run
--
-- ⚠️ الوثائق (هوية وشهادات) بيانات شخصية حساسة:
--    المخزن خاص، لا يراها إلا صاحبها ومدير المنصة (role = admin).

-- 1) طلبات التوثيق: طلب واحد لكل أستاذ
create table if not exists public.verification_requests (
  teacher_id     uuid primary key references public.profiles (id) on delete cascade,
  status         text not null default 'pending'
                 check (status in ('pending', 'approved', 'flagged', 'rejected')),
  doc_university text not null,
  doc_id         text not null,
  doc_pro        text not null,
  reject_reason  text,
  submitted_at   timestamptz not null default now(),
  reviewed_at    timestamptz,
  reviewed_by    uuid references public.profiles (id)
);

alter table public.verification_requests enable row level security;

-- يرى الأستاذ طلبه فقط، ويرى المدير كل الطلبات.
-- الكتابة عبر submit_verification فقط (والمراجعة من المدير في الجزء 17-ب)
drop policy if exists verification_select on public.verification_requests;
create policy verification_select on public.verification_requests
  for select to authenticated
  using (teacher_id = auth.uid() or coalesce(public.my_role(), '') = 'admin');
revoke insert, update, delete on public.verification_requests from anon, authenticated;

-- 2) مخزن خاص للوثائق: صور أو PDF، 10 ميغا كحد أقصى
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'verification-docs', 'verification-docs', false, 10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
)
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists verification_docs_insert on storage.objects;
create policy verification_docs_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'verification-docs'
    and (storage.foldername(name))[1] = auth.uid()::text
    and coalesce(public.my_role(), '') = 'teacher'
  );

drop policy if exists verification_docs_select on storage.objects;
create policy verification_docs_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'verification-docs'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or coalesce(public.my_role(), '') = 'admin'
    )
  );

-- 3) تقديم الطلب (أو إعادة التقديم بعد الرفض فقط)
create or replace function public.submit_verification(
  p_university text,
  p_id         text,
  p_pro        text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_status text;
begin
  if auth.uid() is null or coalesce(public.my_role(), '') <> 'teacher' then
    raise exception 'teachers only';
  end if;

  -- كل وثيقة يجب أن تكون داخل مجلد الأستاذ نفسه
  if p_university not like (auth.uid()::text || '/%')
     or p_id not like (auth.uid()::text || '/%')
     or p_pro not like (auth.uid()::text || '/%') then
    raise exception 'invalid file';
  end if;

  select status into v_status
  from public.verification_requests
  where teacher_id = auth.uid();

  if v_status is not null and v_status <> 'rejected' then
    raise exception 'already submitted';
  end if;

  insert into public.verification_requests
    (teacher_id, status, doc_university, doc_id, doc_pro)
  values (auth.uid(), 'pending', p_university, p_id, p_pro)
  on conflict (teacher_id) do update
    set status         = 'pending',
        doc_university = excluded.doc_university,
        doc_id         = excluded.doc_id,
        doc_pro        = excluded.doc_pro,
        reject_reason  = null,
        submitted_at   = now(),
        reviewed_at    = null,
        reviewed_by    = null;
end;
$$;

revoke all on function public.submit_verification(text, text, text) from public, anon;
grant execute on function public.submit_verification(text, text, text) to authenticated;

notify pgrst, 'reload schema';