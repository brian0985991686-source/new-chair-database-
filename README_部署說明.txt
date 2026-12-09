智椅工坊 Data Center｜全新獨立網站

1. 在 GitHub 建立全新的 Repository（例如 chair-data-center）。
2. 將本資料夾全部檔案上傳至新 Repository 根目錄。
3. Settings → Pages → Deploy from a branch → main → /(root)。
4. 第一次使用前，確認原 Supabase 已執行 data_center_setup.sql，並將 YOUR_ADMIN_EMAIL 改成要授權的管理員 Email 後執行。若原本已正確執行，不必重複執行。
5. index.html 使用獨立登入狀態（chair_dc_auth），以既有 Supabase 帳號登入；管理員權限由 admin_data_center_events RPC 檢查。
6. Main 部署後，打開 data.html，搜尋 MAIN_SYSTEM_URL，填入 Main 的 GitHub Pages 網址。
7. 本網站沿用原本 Supabase 專案，不會建立第二套資料庫。
