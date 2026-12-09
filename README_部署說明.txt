智椅工坊 Data Center v3 部署說明

1. 先備份目前 Data Center GitHub Repository。
2. 將 index.html 與 data_center_setup.sql 放在 Repository 根目錄。
3. Supabase > SQL Editor > New query，貼上並執行 data_center_setup.sql。
4. 確認 SQL 執行成功後，等待 GitHub Pages 更新。
5. 使用原本 Main 登入過的同一個瀏覽器開啟 Data Center。兩站同為 github.io 網域時，localStorage 可共用同源儲存。
6. 若 Main 與 Data Center 使用不同主機/網域，登入工作階段不會共用；需另做獨立登入流程。

本版以 Main 原始程式碼中實際呼叫的六張 Supabase public 資料表為範圍：
event, station_flow, station_wip, sim_result, user_settings, flow_share。

RPC：
- admin_data_center_overview()
- admin_data_center_table(p_table, p_limit, p_offset)

本版使用分頁讀取，避免一次把所有資料塞入單一 JSON 回應。
完整 Excel 匯出會逐頁讀取所選資料表的所有資料列。
只讀，不提供修改或刪除來源資料的功能。

注意：
- 管理員 Email 必須已註冊於 Supabase Auth。
- 如果 Main 專案未建立某張資料表，總覽會明確標示「不存在」，不會用假資料補齊。
- 資料表欄位會從 information_schema 動態取得，不假設固定欄位名稱。
- 尚未在使用者的 Supabase 專案上實際執行驗證；部署後請依頁面錯誤訊息確認權限與資料表存在狀況。
