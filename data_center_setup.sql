-- 智椅工坊 Data Center 完整資料中心（唯讀管理員 RPC）
-- 使用前提：管理員 Email 已經在 Supabase Auth 註冊。
-- 本 SQL 不會刪除或修改 event / station_flow / station_wip / sim_result / user_settings 原始資料。

create table if not exists public.data_center_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.data_center_admins enable row level security;
revoke all on public.data_center_admins from anon, authenticated;

-- 管理員授權：使用者指定的 Email
insert into public.data_center_admins (user_id)
select id from auth.users
where lower(email) = lower('brian0985991686@gmail.com')
on conflict (user_id) do nothing;

-- 一次回傳 Main 實際使用的五張雲端資料表，所有欄位均保留。
create or replace function public.admin_data_center_all()
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  result jsonb;
begin
  if auth.uid() is null then
    raise exception '請先登入';
  end if;

  if not exists (
    select 1 from public.data_center_admins a where a.user_id = auth.uid()
  ) then
    raise exception 'FORBIDDEN: 此帳號不是 Data Center 管理員';
  end if;

  select jsonb_build_object(
    'event', coalesce((
      select jsonb_agg(
        to_jsonb(e) || jsonb_build_object('user_email', u.email)
        order by e.start_time desc nulls last
      )
      from public.event e
      left join auth.users u on u.id = e.owner
    ), '[]'::jsonb),
    'station_flow', coalesce((
      select jsonb_agg(to_jsonb(x)) from public.station_flow x
    ), '[]'::jsonb),
    'station_wip', coalesce((
      select jsonb_agg(to_jsonb(x)) from public.station_wip x
    ), '[]'::jsonb),
    'sim_result', coalesce((
      select jsonb_agg(to_jsonb(x)) from public.sim_result x
    ), '[]'::jsonb),
    'user_settings', coalesce((
      select jsonb_agg(to_jsonb(x)) from public.user_settings x
    ), '[]'::jsonb)
  ) into result;

  return result;
end;
$$;

-- 移除舊函式的公開執行權限；新函式只允許已登入使用者呼叫，函式內再檢查管理員名單。
revoke all on function public.admin_data_center_all() from public, anon;
grant execute on function public.admin_data_center_all() to authenticated;

-- 保留舊 RPC，避免舊版頁面尚未更新時立即失效；新頁面使用 admin_data_center_all。
notify pgrst, 'reload schema';
