# 智椅工坊 Data Center v3（管理員＋個人資料模式）

本版保留管理員的跨帳號唯讀總覽，並新增訪客／一般使用者的個人資料檢視。

## 使用方式

- **管理員**：若登入帳號在 `data_center_admins` 名單中，沿用 `admin_data_center_overview()` 與 `admin_data_center_table()`，可查看管理範圍內的跨帳號總覽。
- **訪客／一般使用者**：若不是 Data Center 管理員，頁面會自動切換到「我的資料總覽」，只查詢目前登入 UUID 的資料。
- 個人模式讀取時同時帶入 `owner=eq.<目前使用者 UUID>`，並由 Supabase RLS 再次限制，因此不會把其他人的資料交給訪客。
- 所有模式均為唯讀，不提供修改或刪除來源資料的功能。

## 涵蓋的資料表

| 資料表 | 說明 |
|---|---|
| `event` | 生產事件 |
| `station_flow` | 工站流程 |
| `station_wip` | 在製品 WIP |
| `sim_result` | 模擬結果 |
| `user_settings` | 使用者設定 |
| `flow_share` | 流程分享 |

## 部署

1. 備份目前 Data Center Repository。
2. 將本資料夾中的 `index.html` 放到 Data Center Repository 根目錄，取代舊版前端。
3. 若原本已執行 `data_center_setup.sql`，且管理員總覽目前正常，這次只換前端即可，不必重建資料表，也不要執行任何 DROP／清空資料 SQL。
4. 在 Main 的 `index.html` 搜尋 `DATA_CENTER_URL`，將預設文字改成 Data Center 的 GitHub Pages 完整網址。
5. 使用同一個瀏覽器、同一個 `github.io` 主機先登入 Main（訪客也可以），再開啟 Data Center。若兩站不同主機／網域，瀏覽器不會共用 `localStorage` 登入狀態。
6. Data Center 的返回主系統連結目前使用 `MAIN_URL='../new-chair/'`。若你的 Main Repository 路徑不是 `/new-chair/`，請將 `MAIN_URL` 改成 Main 的 GitHub Pages 完整網址。

## 個人模式的資料庫前提

主系統的六張資料表需具備 `owner` 欄位，並允許 `authenticated` 角色讀取本人資料，RLS 條件為 `owner = auth.uid()`。匿名訪客登入後使用 Supabase `authenticated` role，因此可依相同規則讀取自己的 UUID 資料。不要為了訪客模式開放 `anon` 角色讀取，也不要把 `service_role` 金鑰放進前端。

若個人模式顯示「無個人讀取權」，請檢查該表的 `owner` 欄位、`authenticated` 的 SELECT 權限與本人資料 RLS policy；不需要放寬成讀取所有人的資料。

## 檔案

- `index.html`：Data Center 前端（GitHub Pages 部署）。
- `data_center_setup.sql`：管理員名單表與唯讀管理員 RPC。既有管理員總覽正常時不需要重複執行。
- `README_部署說明.txt`：部署步驟與權限說明。

## 驗證狀態

已做前端 JavaScript 語法檢查；尚未連線到你的 Supabase 專案完成實際登入與資料讀取測試。部署後應分別用訪客帳號與管理員帳號測試，確認訪客只看到自己的資料、管理員維持原有總覽。
