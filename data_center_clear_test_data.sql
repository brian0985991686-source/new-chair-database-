-- 智椅工坊 Data Center v3
-- Main 業務資料表的唯讀管理 RPC，以及管理員專用清空測試資料 RPC。
-- 執行前確認管理員已在 Supabase Auth 註冊。
-- 本檔僅建立／更新函式；不會自動清除資料。只有管理員手動呼叫清空 RPC 才會刪除測試資料。

create table if not exists public.data_center_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.data_center_admins enable row level security;
revoke all on public.data_center_admins from anon, authenticated;

insert into public.data_center_admins (user_id)
select id
from auth.users
where lower(email) = lower('brian0985991686@gmail.com')
on conflict (user_id) do nothing;

-- 回傳六張表的存在狀態、筆數、欄位結構。
create or replace function public.admin_data_center_overview()
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_catalog
as $$
declare
  v_table text;
  v_label text;
  v_exists boolean;
  v_count bigint;
  v_columns jsonb;
  v_items jsonb := '[]'::jsonb;
  v_result jsonb;
begin
  if auth.uid() is null then
    raise exception '請先登入';
  end if;

  if not exists (
    select 1 from public.data_center_admins a where a.user_id = auth.uid()
  ) then
    raise exception 'FORBIDDEN: 此帳號不是 Data Center 管理員';
  end if;

  for v_table, v_label in
    select * from (values
      ('event','生產事件'),
      ('station_flow','工站流程'),
      ('station_wip','在製品 WIP'),
      ('sim_result','模擬結果'),
      ('user_settings','使用者設定'),
      ('flow_share','流程分享'),
      ('sim_bom','模擬 BOM')
    ) as t(table_name, label)
  loop
    v_exists := to_regclass(format('public.%I', v_table)) is not null;
    v_count := 0;
    v_columns := '[]'::jsonb;

    if v_exists then
      execute format('select count(*) from public.%I', v_table) into v_count;

      select coalesce(
        jsonb_agg(
          jsonb_build_object(
            'name', column_name,
            'type', data_type,
            'nullable', is_nullable = 'YES',
            'ordinal', ordinal_position
          ) order by ordinal_position
        ),
        '[]'::jsonb
      )
      into v_columns
      from information_schema.columns
      where table_schema = 'public' and table_name = v_table;
    end if;

    v_items := v_items || jsonb_build_array(
      jsonb_build_object(
        'name', v_table,
        'label', v_label,
        'exists', v_exists,
        'count', v_count,
        'columns', v_columns
      )
    );
  end loop;

  v_result := jsonb_build_object(
    'generated_at', now(),
    'tables', v_items
  );

  return v_result;
end;
$$;

-- 分頁讀取指定資料表。只允許白名單中的六張表。
create or replace function public.admin_data_center_table(
  p_table text,
  p_limit integer default 100,
  p_offset integer default 0
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_catalog
as $$
declare
  v_total bigint;
  v_rows jsonb;
  v_columns jsonb;
begin
  if auth.uid() is null then
    raise exception '請先登入';
  end if;

  if not exists (
    select 1 from public.data_center_admins a where a.user_id = auth.uid()
  ) then
    raise exception 'FORBIDDEN: 此帳號不是 Data Center 管理員';
  end if;

  if p_table not in (
    'event','station_flow','station_wip',
    'sim_result','user_settings','flow_share','sim_bom'
  ) then
    raise exception '不允許讀取此資料表';
  end if;

  if to_regclass(format('public.%I', p_table)) is null then
    return jsonb_build_object(
      'table', p_table,
      'exists', false,
      'total', 0,
      'rows', '[]'::jsonb,
      'columns', '[]'::jsonb
    );
  end if;

  p_limit := greatest(1, least(coalesce(p_limit,100), 1000));
  p_offset := greatest(0, coalesce(p_offset,0));

  execute format('select count(*) from public.%I', p_table)
    into v_total;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'name', column_name,
        'type', data_type,
        'nullable', is_nullable = 'YES',
        'ordinal', ordinal_position
      ) order by ordinal_position
    ),
    '[]'::jsonb
  )
  into v_columns
  from information_schema.columns
  where table_schema = 'public' and table_name = p_table;

  execute format(
    'select coalesce(jsonb_agg(to_jsonb(q)), ''[]''::jsonb)
       from (select * from public.%I order by ctid limit $1 offset $2) q',
    p_table
  )
  into v_rows
  using p_limit, p_offset;

  return jsonb_build_object(
    'table', p_table,
    'exists', true,
    'total', v_total,
    'offset', p_offset,
    'limit', p_limit,
    'rows', v_rows,
    'columns', v_columns
  );
end;
$$;

revoke all on function public.admin_data_center_overview() from public, anon;
revoke all on function public.admin_data_center_table(text, integer, integer) from public, anon;

grant execute on function public.admin_data_center_overview() to authenticated;
grant execute on function public.admin_data_center_table(text, integer, integer) to authenticated;

notify pgrst, 'reload schema';


-- 管理員專用：清除所有測試業務資料，不刪除 Auth 帳號、資料表、RLS 或管理員名單。
-- 僅處理白名單內的七張資料表；sim_bom 不存在時會自動略過。
-- 不使用 CASCADE：若白名單外有外鍵參照，TRUNCATE 會安全失敗且整筆交易回滾。
create or replace function public.admin_data_center_clear_test_data()
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_catalog
as $$
declare
  v_table text;
  v_tables text[] := array[
    'event', 'station_flow', 'station_wip', 'sim_result',
    'user_settings', 'flow_share', 'sim_bom'
  ];
  v_target_sql text;
  v_count bigint;
  v_total bigint := 0;
  v_counts jsonb := '{}'::jsonb;
begin
  if auth.uid() is null then
    raise exception '請先登入';
  end if;

  if not exists (
    select 1 from public.data_center_admins a where a.user_id = auth.uid()
  ) then
    raise exception 'FORBIDDEN: 只有 Data Center 管理員可以清空測試資料';
  end if;

  -- 先記錄清除前筆數，供前端顯示；缺少的選用資料表會略過。
  foreach v_table in array v_tables loop
    if to_regclass(format('%I.%I', 'public', v_table)) is not null then
      execute format('select count(*) from %I.%I', 'public', v_table)
        into v_count;
      v_counts := v_counts || jsonb_build_object(v_table, v_count);
      v_total := v_total + v_count;
    end if;
  end loop;

  select string_agg(format('%I.%I', 'public', t), ', ' order by ord)
    into v_target_sql
  from unnest(v_tables) with ordinality as x(t, ord)
  where to_regclass(format('%I.%I', 'public', t)) is not null;

  if v_target_sql is not null then
    execute 'TRUNCATE TABLE ' || v_target_sql || ' RESTART IDENTITY';
  end if;

  return jsonb_build_object(
    'success', true,
    'cleared_total', v_total,
    'tables', v_counts,
    'cleared_at', now()
  );
end;
$$;

revoke all on function public.admin_data_center_clear_test_data() from public, anon;
grant execute on function public.admin_data_center_clear_test_data() to authenticated;

notify pgrst, 'reload schema';
