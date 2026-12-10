# 智椅工坊 Data Center v4（訪客個人資料＋管理員清空測試資料）

## 版本功能
- 管理員：跨帳號資料總覽、資料表瀏覽與匯出，並可使用「清空測試資料」功能。
- 訪客／一般使用者：只查看目前登入 UUID 自己的資料，唯讀且沒有清空權限。
- 支援 `event`、`station_flow`、`station_wip`、`sim_result`、`user_settings`、`flow_share`；若資料庫存在 `sim_bom`，也會列入總覽與清除範圍。

## 清除範圍與保留項目
管理員按下清空按鈕並完成兩階段確認後，會清空以上白名單資料表的所有資料（包含所有帳號的測試資料，不限目前登入者）。不會刪除 Supabase Auth 的 Gmail／訪客登入帳號、`data_center_admins` 管理員名單、資料表結構、欄位、RLS 政策或登入工作階段。

清除使用資料庫端 `SECURITY DEFINER` 函式，並在資料庫端驗證目前 `auth.uid()` 是否位於 `data_center_admins`。前端隱藏按鈕只是介面處理，不是安全邊界。函式不使用 `CASCADE`；若有白名單以外的外鍵表參照來源資料表，資料庫會拒絕清除並回滾，不會擅自刪除其他表。

## 部署步驟
1. 備份目前 Data Center GitHub Repository。
2. 在 Supabase SQL Editor 執行本資料夾的 `data_center_clear_test_data.sql`。此 SQL 只建立／更新 RPC，不會在執行時自動刪除資料，也不含 DROP TABLE。
3. 將本資料夾 `index.html` 上傳到 Data Center GitHub Repository 根目錄，取代舊版。
4. 等 GitHub Pages 更新，使用管理員帳號登入資料中心。
5. 確認總覽可正常讀取後，按「清空測試資料」，閱讀警告並輸入指定文字完成確認。
6. 清除後按「重新掃描資料庫」，確認來源資料筆數歸零。

## 注意事項
- 一般使用者／訪客不會看到清空按鈕；即使手動呼叫 RPC，也會被資料庫管理員檢查拒絕。
- 此操作會清除所有帳號在白名單資料表內的資料，不只管理員自己的資料。若其中有要保留的正式資料，請先匯出備份。
- `sim_bom` 為選用資料表；若不存在會自動略過。
- 若清空失敗並出現外鍵錯誤，請不要自行改成 `CASCADE`，先檢查外鍵依賴。
- 尚未連線你的 Supabase 專案完成實際執行測試；前端 JavaScript 語法檢查需在部署前再驗證。

## 檔案
- `index.html`：前端資料中心。
- `data_center_setup.sql`：完整的非破壞性設定與函式定義（可建立／更新管理員資料表與 RPC；不會自動清除資料）。
- `data_center_clear_test_data.sql`：供目前已部署版本更新 RPC 使用的 SQL。
- `README_部署說明.txt`：快速部署說明。
