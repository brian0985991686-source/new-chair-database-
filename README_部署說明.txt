智椅工坊 Data Center v3｜訪客個人資料版部署說明

1. 備份目前 Data Center GitHub Repository。
2. 將本資料夾中的 index.html 放到 Data Center Repository 根目錄，取代舊版前端。
3. 若原本已執行 data_center_setup.sql，且管理員資料總覽正常，這次只換前端即可；不必重建資料表，也不要執行 DROP／清空資料 SQL。
4. 在 Main 的 index.html 搜尋 DATA_CENTER_URL，將預設文字換成 Data Center 的 GitHub Pages 完整網址。
5. 使用同一個瀏覽器、同一個 github.io 主機先登入 Main（訪客或 Email 帳號皆可），再開啟 Data Center。
6. Data Center 的 MAIN_URL 預設為 ../new-chair/。若 Main Repository 路徑不同，請改成 Main 的 GitHub Pages 完整網址。

登入後的行為：
- Data Center 管理員：沿用原本管理員 RPC，查看跨帳號總覽。
- 訪客／一般使用者：自動切換「我的資料總覽」，只查詢 owner 等於目前登入 UUID 的資料，並同時受 Supabase RLS 保護。
- 個人模式為唯讀，不會寫入、修改或刪除生產紀錄。

個人模式要求：六張來源表需有 owner 欄位；authenticated 角色具備 SELECT 權限；RLS policy 限制 owner = auth.uid()。Supabase Anonymous Auth 的訪客使用 authenticated role，因此能套用相同本人資料規則。不要開放 anon 讀取，也不要將 service_role key 放進前端。

若看到「無個人讀取權」，檢查該資料表的 owner 欄位、authenticated SELECT 權限與本人資料 RLS policy。不要把權限改成所有人可讀。

資料表：event、station_flow、station_wip、sim_result、user_settings、flow_share。
前端 JavaScript 已通過語法檢查；尚未在你的 Supabase 專案上完成實際登入測試。
