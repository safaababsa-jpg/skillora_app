-- Skillora | الخطوة 18-ب: أجهزة إشعارات الهاتف
-- شغّليه بعد 015: SQL Editor > New query > Run

create table if not exists public.device_tokens (
  token      text primary key,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  lang       text not null default 'ar',
  updated_at timestamptz not null default now()
);
create index if not exists device_tokens_user_idx on public.device_tokens (user_id);

-- لا قراءة ولا كتابة مباشرة من التطبيق
alter table public.device_tokens enable row level security;
revoke all on public.device_tokens from anon, authenticated;

-- تسجيل الجهاز باسم المستخدم الحالي (وينتقل إليه إذا كان لحساب سابق)
create or replace function public.register_device(p_token text, p_lang text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or coalesce(p_token, '') = '' then
    raise exception 'not allowed';
  end if;
  insert into public.device_tokens (token, user_id, lang)
  values (p_token, auth.uid(), coalesce(p_lang, 'ar'))
  on conflict (token) do update
    set user_id = excluded.user_id, lang = excluded.lang, updated_at = now();
end;
$$;

revoke all on function public.register_device(text, text) from public, anon;
grant execute on function public.register_device(text, text) to authenticated;

notify pgrst, 'reload schema';