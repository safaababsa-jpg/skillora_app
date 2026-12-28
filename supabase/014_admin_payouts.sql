-- Skillora | الخطوة 17-ج: إدارة طلبات السحب
-- شغّليه بعد 013: SQL Editor > New query > Run

-- 1) الطلبات المنتظرة (للمدير فقط)
create or replace function public.admin_payouts()
returns table (
  id         uuid,
  full_name  text,
  email      text,
  amount     integer,
  method     text,
  account    text,
  created_at timestamptz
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
    select r.id, p.full_name, p.email, r.amount, r.method, r.account, r.created_at
    from public.payout_requests r
    join public.profiles p on p.id = r.teacher_id
    where r.status = 'pending'
    order by r.created_at;
end;
$$;

-- 2) قرار المدير: مدفوع أو مرفوض (المبلغ المرفوض يرجع للرصيد تلقائياً)
create or replace function public.review_payout(p_id uuid, p_paid boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(public.my_role(), '') <> 'admin' then
    raise exception 'admins only';
  end if;
  if p_paid is null then
    raise exception 'decision required';
  end if;

  update public.payout_requests r
     set status = case when p_paid then 'paid' else 'rejected' end
   where r.id = p_id and r.status = 'pending';

  if not found then
    raise exception 'request not found';
  end if;
end;
$$;

revoke all on function public.admin_payouts() from public, anon;
revoke all on function public.review_payout(uuid, boolean) from public, anon;
grant execute on function public.admin_payouts() to authenticated;
grant execute on function public.review_payout(uuid, boolean) to authenticated;

notify pgrst, 'reload schema';