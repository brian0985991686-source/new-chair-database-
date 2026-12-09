智椅工坊 Data Center v2

檔案：
- index.html：獨立網站首頁（GitHub Pages 會自動開啟）
- data_center_setup.sql：建立管理員權限與完整資料讀取 RPC

部署：
1. 將本資料夾內所有檔案上傳到 Data Center 專用 GitHub Repository 根目錄。
2. Supabase SQL Editor 執行 data_center_setup.sql。
3. GitHub Repository > Settings > Pages > Deploy from a branch > main > /(root)。
4. 開啟新的 GitHub Pages 網址。
5. 先在主系統登入，再開啟 Data Center（同一個 github.io 網域的不同 Repository 路徑可共用 localStorage）。
6. 如需從 Data Center 返回 Main，先在 index.html 將 MAIN_URL 設為 Main 的完整 GitHub Pages 網址。

資料表：event、station_flow、station_wip、sim_result、user_settings。
本版為唯讀資料中心，不會修改或刪除原始資料。完整匯出會將五張資料表分別匯出成 Excel 工作表。

注意：管理員 Email 必須已存在於 Supabase Auth。若 SQL 執行時提示某張資料表不存在，請先停止，不要自行建立空表；回傳錯誤訊息以便依實際 schema 修正。
