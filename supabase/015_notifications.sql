-- Skillora | الخطوة 18-أ: الإشعارات داخل التطبيق
-- شغّليه بعد 014: SQL Editor > New query > Run

create table if not exists public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  type       text not null,
  data       jsonb not null default '{}'::jsonb,
  read_at    timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx
  on public.notifications (user_id, created_at desc);

alter table public.notifications enable row level security;

-- كل مستخدم يقرأ إشعاراته، ويعدّل read_at فقط. الإنشاء عبر السيرفر وحده
revoke all on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;

drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications
  for select to authenticated using (user_id = auth.uid());

drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications
  for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- 1) درس جديد: لمشتري الدورة (إشعار واحد غير مقروء لكل دورة في الساعة)
create or replace function public.notify_new_lesson()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.notifications (user_id, type, data)
  select p.user_id, 'new_lesson',
         jsonb_build_object('course_id', c.id, 'course', c.title)
  from public.purchases p
  join public.courses c on c.id = p.course_id
  where c.id = new.course_id
    and c.published
    and not exists (
      select 1 from public.notifications n
      where n.user_id = p.user_id
        and n.type = 'new_lesson'
        and n.read_at is null
        and n.data ->> 'course_id' = c.id::text
        and n.created_at > now() - interval '1 hour'
    );
  return new;
end;
$$;
drop trigger if exists lessons_notify on public.lessons;
create trigger lessons_notify after insert on public.lessons
  for each row execute function public.notify_new_lesson();

-- 2) اشتراك جديد: للأستاذ
create or replace function public.notify_new_student()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.notifications (user_id, type, data)
  select c.teacher_id, 'new_student',
         jsonb_build_object('course_id', c.id, 'course', c.title)
  from public.courses c
  where c.id = new.course_id;
  return new;
end;
$$;
drop trigger if exists purchases_notify on public.purchases;
create trigger purchases_notify after insert on public.purchases
  for each row execute function public.notify_new_student();

-- 3) قرار التوثيق: للأستاذ
create or replace function public.notify_verification()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status is distinct from old.status
     and new.status in ('approved', 'rejected') then
    insert into public.notifications (user_id, type, data)
    values (
      new.teacher_id,
      'verification_' || new.status,
      jsonb_build_object('reason', new.reject_reason)
    );
  end if;
  return new;
end;
$$;
drop trigger if exists verification_notify on public.verification_requests;
create trigger verification_notify after update on public.verification_requests
  for each row execute function public.notify_verification();

-- 4) قرار السحب: للأستاذ
create or replace function public.notify_payout()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status is distinct from old.status
     and new.status in ('paid', 'rejected') then
    insert into public.notifications (user_id, type, data)
    values (
      new.teacher_id,
      'payout_' || new.status,
      jsonb_build_object('amount', new.amount)
    );
  end if;
  return new;
end;
$$;
drop trigger if exists payouts_notify on public.payout_requests;
create trigger payouts_notify after update on public.payout_requests
  for each row execute function public.notify_payout();

notify pgrst, 'reload schema';