-- Skillora | الخطوة 14-ب: الأرباح وطلبات السحب
-- شغّليه بعد 005: SQL Editor > New query > Run

-- 1) ثوابت المنصة (غيّريها هنا فقط، والتطبيق يقرأها من السيرفر)
create or replace function public.platform_percent()
returns integer language sql immutable as $$ select 20 $$;

create or replace function public.payout_min()
returns integer language sql immutable as $$ select 5000 $$;

-- 2) جدول طلبات السحب
create table if not exists public.payout_requests (
  id         uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  amount     integer not null check (amount > 0),
  method     text not null check (method in ('baridimob', 'ccp', 'bank')),
  account    text not null check (char_length(account) between 6 and 40),
  status     text not null default 'pending' check (status in ('pending', 'paid', 'rejected')),
  created_at timestamptz not null default now()
);
create index if not exists payout_requests_teacher_idx
  on public.payout_requests (teacher_id, created_at desc);

alter table public.payout_requests enable row level security;

-- الأستاذ يرى طلباته فقط. الكتابة عبر request_payout فقط،
-- وتغيير الحالة (مدفوع / مرفوض) يتم من لوحة Supabase بيد الإدارة
drop policy if exists payouts_select on public.payout_requests;
create policy payouts_select on public.payout_requests
  for select to authenticated
  using (teacher_id = auth.uid());
revoke insert, update, delete on public.payout_requests from anon, authenticated;

-- 3) أرقام الأستاذ: الإجمالي وحصته وما طلبه والمتاح (داخلية، لا تُستدعى من التطبيق)
create or replace function public.payout_figures(p_teacher uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  with g as (
    select coalesce(sum(p.amount), 0)::bigint as gross
    from public.purchases p
    join public.courses c on c.id = p.course_id
    where c.teacher_id = p_teacher
  ),
  r as (
    select coalesce(sum(amount), 0)::bigint as requested
    from public.payout_requests
    where teacher_id = p_teacher and status <> 'rejected'
  )
  select jsonb_build_object(
    'gross',            g.gross,
    'share',            g.gross * (100 - public.platform_percent()) / 100,
    'requested',        r.requested,
    'available',        g.gross * (100 - public.platform_percent()) / 100 - r.requested,
    'platform_percent', public.platform_percent(),
    'min_payout',       public.payout_min()
  )
  from g, r;
$$;
revoke all on function public.payout_figures(uuid) from public, anon, authenticated;

-- 4) رصيد الأستاذ الحالي
create or replace function public.teacher_balance()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select public.payout_figures(auth.uid());
$$;

-- 5) طلب سحب: يتحقق السيرفر من الدور والحد الأدنى والرصيد
create or replace function public.request_payout(p_amount integer, p_method text, p_account text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v   jsonb;
  pid uuid;
begin
  if auth.uid() is null or coalesce(public.my_role(), '') <> 'teacher' then
    raise exception 'teachers only';
  end if;
  if p_method not in ('baridimob', 'ccp', 'bank') then
    raise exception 'invalid method';
  end if;
  if char_length(trim(coalesce(p_account, ''))) < 6 then
    raise exception 'invalid account';
  end if;
  if p_amount is null or p_amount < public.payout_min() then
    raise exception 'below minimum';
  end if;

  -- يمنع طلبين متزامنين من تجاوز الرصيد
  perform pg_advisory_xact_lock(hashtext(auth.uid()::text));

  v := public.payout_figures(auth.uid());
  if p_amount > (v ->> 'available')::bigint then
    raise exception 'insufficient balance';
  end if;

  insert into public.payout_requests (teacher_id, amount, method, account)
  values (auth.uid(), p_amount, p_method, trim(p_account))
  returning id into pid;

  return pid;
end;
$$;

revoke all on function public.teacher_balance() from public, anon;
revoke all on function public.request_payout(integer, text, text) from public, anon;
grant execute on function public.teacher_balance() to authenticated;
grant execute on function public.request_payout(integer, text, text) to authenticated;

notify pgrst, 'reload schema';