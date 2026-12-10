智椅工坊 Data Center v4 部署說明

一、先備份目前的 Data Center Repository 與重要測試資料。
二、在 Supabase SQL Editor 執行 data_center_clear_test_data.sql。此 SQL 不會自動刪資料、不含 DROP TABLE；它只建立／更新唯讀查詢函式與管理員專用清除函式。
三、把 index.html 上傳至 Data Center GitHub Repository 根目錄並取代舊檔。
四、用管理員帳號開啟資料中心，確認資料總覽正常。
五、按「清空測試資料」，先閱讀警告，再輸入「清空測試資料」完成二次確認。
六、按「重新掃描資料庫」，確認筆數變成 0。

清除範圍：event、station_flow、station_wip、sim_result、user_settings、flow_share，以及若存在的 sim_bom。此操作會清除所有帳號在這些表中的資料，不是只清除目前登入者。
保留項目：Gmail／訪客登入帳號、data_center_admins 管理員名單、資料表和欄位、RLS 政策、登入設定。

安全限制：清空動作由資料庫函式檢查 data_center_admins 管理員身分；訪客及一般使用者無權執行。函式不使用 CASCADE；若白名單外有外鍵依賴，清除會失敗並回滾，請勿自行改成 CASCADE。

注意：尚未在你的 Supabase 專案上做實際資料刪除測試。執行清空前請先匯出任何需要保留的資料。
