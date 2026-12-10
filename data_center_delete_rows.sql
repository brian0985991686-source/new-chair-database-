-- 智椅工坊 Data Center：網頁單筆／多筆刪除功能
-- 本檔只建立刪除 RPC，不會在執行 SQL 時自動刪除任何資料。
-- 管理員可刪除白名單資料表中的紀錄；訪客／一般使用者只能刪除 owner = auth.uid() 的自己的紀錄。
-- 不刪除 Auth 帳號、資料表、欄位、RLS 或管理員名單。

create or replace function public.data_center_delete_rows(
  p_table text,
  p_rows jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_catalog
as $$
declare
  v_is_admin boolean := false;
  v_has_owner boolean := false;
  v_row jsonb;
  v_one_deleted integer := 0;
  v_deleted integer := 0;
begin
  if auth.uid() is null then
    raise exception '請先登入後再刪除資料';
  end if;

  if p_table is null or p_table not in (
    'event', 'station_flow', 'station_wip',
    'sim_result', 'user_settings', 'flow_share'
  ) then
    raise exception '不允許刪除此資料表';
  end if;

  if to_regclass(format('%I.%I', 'public', p_table)) is null then
    raise exception '資料表不存在：%', p_table;
  end if;

  if p_rows is null then
    raise exception '沒有選取要刪除的資料';
  end if;
  if jsonb_typeof(p_rows) <> 'array' then
    raise exception '資料格式錯誤，請重新選取資料';
  end if;
  if jsonb_array_length(p_rows) = 0 then
    raise exception '沒有選取要刪除的資料';
  end if;

  if jsonb_array_length(p_rows) > 250 then
    raise exception '單次最多刪除 250 筆，請分批操作';
  end if;

  select exists (
    select 1
    from public.data_center_admins a
    where a.user_id = auth.uid()
  ) into v_is_admin;

  -- 非管理員只能刪除有 owner 欄位、且 owner 等於本人 UUID 的資料。
  if not v_is_admin then
    select exists (
      select 1
      from information_schema.columns c
      where c.table_schema = 'public'
        and c.table_name = p_table
        and c.column_name = 'owner'
    ) into v_has_owner;

    if not v_has_owner then
      raise exception 'FORBIDDEN: 此資料表沒有個人 owner 欄位，只有管理員可以刪除';
    end if;
  end if;

  for v_row in
    select value from jsonb_array_elements(p_rows)
  loop
    if jsonb_typeof(v_row) <> 'object' then
      raise exception '資料格式錯誤，請重新載入資料表後再試';
    end if;

    if v_is_admin then
      execute format(
        'with target as (
           select t.ctid
           from public.%I as t
           where to_jsonb(t) = $1
           limit 1
         )
         delete from public.%I as d
         using target as x
         where d.ctid = x.ctid',
        p_table, p_table
      ) using v_row;
    else
      execute format(
        'with target as (
           select t.ctid
           from public.%I as t
           where to_jsonb(t) = $1
             and t.owner = $2
           limit 1
         )
         delete from public.%I as d
         using target as x
         where d.ctid = x.ctid',
        p_table, p_table
      ) using v_row, auth.uid();
    end if;

    get diagnostics v_one_deleted = row_count;
    v_deleted := v_deleted + v_one_deleted;
  end loop;

  if v_deleted = 0 then
    raise exception '沒有刪除任何資料：紀錄可能已被刪除、更新，或不屬於目前帳號';
  end if;

  return jsonb_build_object(
    'success', true,
    'table', p_table,
    'deleted', v_deleted,
    'is_admin', v_is_admin,
    'deleted_at', now()
  );
end;
$$;

revoke all on function public.data_center_delete_rows(text, jsonb) from public, anon;
grant execute on function public.data_center_delete_rows(text, jsonb) to authenticated;

notify pgrst, 'reload schema';
