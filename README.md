# 智椅工坊 Data Center v3

智椅工坊生產資料的唯讀管理介面。資料來自主系統（Main）實際使用的 Supabase 資料表，
本介面只讀取、統計與匯出，不會修改或刪除來源資料。

## 涵蓋的資料表

| 資料表 | 說明 |
|---|---|
| `event` | 生產事件 |
| `station_flow` | 工站流程 |
| `station_wip` | 在製品 WIP |
| `sim_result` | 模擬結果 |
| `user_settings` | 使用者設定 |
| `flow_share` | 流程分享 |

## 檔案

- `index.html` — Data Center 前端（GitHub Pages 部署）
- `data_center_setup.sql` — Supabase 端設定：管理員名單表與唯讀 RPC
  （`admin_data_center_overview`、`admin_data_center_table`）
- `README_部署說明.txt` — 部署步驟

## 部署

1. 先備份目前 Data Center Repository。
2. 將 `index.html` 與 `data_center_setup.sql` 放在 Repository 根目錄。
3. Supabase > SQL Editor > New query，貼上並執行 `data_center_setup.sql`
   （執行前確認管理員已在 Supabase Auth 註冊）。
4. 確認 SQL 執行成功後，等待 GitHub Pages 更新。
5. 使用原本 Main 登入過的同一個瀏覽器開啟 Data Center。
   兩站同為 github.io 網域時，localStorage 可共用同源儲存。
6. 若 Main 與 Data Center 使用不同主機/網域，登入工作階段不會共用；
   需另做獨立登入流程。

## 安全模型

- RPC 以 `security definer` 執行，但每次呼叫都檢查呼叫者是否在
  `data_center_admins` 名單內；非管理員直接拒絕。
- 管理員名單表啟用 RLS 並撤銷 `anon`、`authenticated` 的直接存取。
- RPC 撤銷 `public`、`anon` 執行權限，僅 `authenticated` 可呼叫。
- 分頁讀取只允許白名單六張表，`p_limit` 夾在 1–1000 之間。
