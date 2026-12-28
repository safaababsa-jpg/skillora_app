-- Skillora | الخطوة 17-ب: مراجعة التوثيق ومنع النشر لغير الموثَّقين
-- شغّليه بعد 012: SQL Editor > New query > Run

-- 1) الطلبات المنتظرة (للمدير فقط)
create or replace function public.admin_verifications()
returns table (
  teacher_id     uuid,
  full_name      text,
  email          text,
  doc_university text,
  doc_id         text,
  doc_pro        text,
  submitted_at   timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if coalesce(public.my_role(), '') <> 'admin' then
    raise exception 'admins only';
  end if;

  return query
    select v.teacher_id, p.full_name, p.email,
           v.doc_university, v.doc_id, v.doc_pro, v.submitted_at
    from public.verification_requests v
    join public.profiles p on p.id = v.teacher_id
    where v.status in ('pending', 'flagged')
    order by v.submitted_at;
end;
$$;

-- 2) قرار المدير: قبول، أو رفض بسبب
create or replace function public.review_verification(
  p_teacher uuid,
  p_approve boolean,
  p_reason  text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(public.my_role(), '') <> 'admin' then
    raise exception 'admins only';
  end if;
  if not p_approve and coalesce(p_reason, '') = '' then
    raise exception 'reason required';
  end if;

  update public.verification_requests v
     set status        = case when p_approve then 'approved' else 'rejected' end,
         reject_reason = case when p_approve then null else p_reason end,
         reviewed_at   = now(),
         reviewed_by   = auth.uid()
   where v.teacher_id = p_teacher
     and v.status in ('pending', 'flagged');

  if not found then
    raise exception 'request not found';
  end if;
end;
$$;

revoke all on function public.admin_verifications() from public, anon;
revoke all on function public.review_verification(uuid, boolean, text) from public, anon;
grant execute on function public.admin_verifications() to authenticated;
grant execute on function public.review_verification(uuid, boolean, text) to authenticated;

-- 3) لا نشر قبل قبول التوثيق (يُفحص في السيرفر)
create or replace function public.guard_course_publish()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_publishing boolean := new.published;
begin
  if tg_op = 'UPDATE' then
    v_publishing := new.published and not old.published;
  end if;

  -- auth.uid() فارغ = تعديل يدوي من لوحة Supabase، وهو مسموح
  if v_publishing
     and auth.uid() is not null
     and not exists (
       select 1 from public.verification_requests v
       where v.teacher_id = new.teacher_id and v.status = 'approved'
     ) then
    raise exception 'teacher not verified';
  end if;

  return new;
end;
$$;

drop trigger if exists courses_publish_guard on public.courses;
create trigger courses_publish_guard
  before insert or update on public.courses
  for each row execute function public.guard_course_publish();

notify pgrst, 'reload schema';