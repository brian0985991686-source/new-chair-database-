-- 智椅工坊 Data Center v3
-- 六張 Main 實際使用的雲端資料表；唯讀管理員 RPC。
-- 執行前確認管理員已在 Supabase Auth 註冊。
-- 不會修改或刪除六張來源資料表中的任何資料。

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
      ('flow_share','流程分享')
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
    'sim_result','user_settings','flow_share'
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
