-- 智椅工坊 Data Center 管理員安全設定
-- 先將下方 YOUR_ADMIN_EMAIL 改成你要授權的管理員登入 Email，再整份貼到 Supabase SQL Editor 執行。
-- 不需要、也絕對不要把 service_role key 放進 HTML。

create table if not exists public.data_center_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.data_center_admins enable row level security;
revoke all on public.data_center_admins from anon, authenticated;

insert into public.data_center_admins (user_id)
select id from auth.users
where lower(email) = lower('YOUR_ADMIN_EMAIL')
on conflict (user_id) do nothing;

create or replace function public.admin_data_center_events()
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare result jsonb;
begin
  if auth.uid() is null then
    raise exception '請先登入';
  end if;
  if not exists (select 1 from public.data_center_admins a where a.user_id = auth.uid()) then
    raise exception 'FORBIDDEN: 此帳號不是 Data Center 管理員';
  end if;

  select coalesce(
    jsonb_agg(
      to_jsonb(e) || jsonb_build_object('user_email', u.email)
      order by e.start_time desc nulls last
    ), '[]'::jsonb
  )
  into result
  from public.event e
  left join auth.users u on u.id = e.owner
  ;
  return result;
end;
$$;

revoke all on function public.admin_data_center_events() from public, anon;
grant execute on function public.admin_data_center_events() to authenticated;
