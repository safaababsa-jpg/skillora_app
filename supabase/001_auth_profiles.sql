-- Skillora | الخطوة 11: جدول الملفات الشخصية والأدوار
-- شغّليه مرة واحدة: Supabase Dashboard > SQL Editor > New query > Run

-- 1) جدول الملفات الشخصية (سطر لكل مستخدم)
create table if not exists public.profiles (
  id             uuid primary key references auth.users (id) on delete cascade,
  full_name      text not null default '',
  email          text,
  phone          text,
  specialization text,
  role           text not null default 'student'
                 check (role in ('student', 'teacher', 'admin')),
  created_at     timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- 2) دالة تقرأ دور المستخدم الحالي (security definer لتفادي تكرار السياسات)
create or replace function public.my_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid()
$$;

-- 3) سياسات الأمان (RLS)
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
  for select to authenticated
  using (id = auth.uid());

-- يعدّل بياناته فقط، ولا يستطيع تغيير دوره بنفسه
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid() and role = public.my_role());

-- 4) إنشاء الملف الشخصي تلقائياً عند التسجيل
-- الدور المسموح من التطبيق: student أو teacher فقط (admin يُعيَّن يدوياً)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  r text := coalesce(new.raw_user_meta_data ->> 'role', 'student');
begin
  if r not in ('student', 'teacher') then
    r := 'student';
  end if;

  insert into public.profiles (id, full_name, email, phone, specialization, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.email,
    new.raw_user_meta_data ->> 'phone',
    new.raw_user_meta_data ->> 'specialization',
    r
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();