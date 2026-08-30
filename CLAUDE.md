# FitMagic — 虛擬試裝App（Claude Code 交接文件）

呢個項目之前一直用 Perplexity Computer（另一個AI agent）開發。而家轉喺 Claude Code 度繼續，呢份文件係完整交接背景。請先讀完呢份文件，先開始任何開發工作。

## 項目係乜

一個Flutter虛擬試裝App，核心賣點：唔使真人相片，靠身材數據+手動選項生成虛擬人，再幫用戶試裝、管理衣櫃、記日程、由AI寵物「湯圓」提供穿搭建議。詳細產品規劃見 `docs/虛擬試裝App規劃文件.md`（同一個repo入面，已包含v1.0原始規劃 + v2.0最新範圍確認）。

## 硬性規則（唔可以改，除非用戶明確話要改）

1. **私隱優先**：唔可以用用戶真人相片做試裝底圖／虛擬人樣貌。虛擬人樣貌淨係用「手動揀選項」（膚色、髮型等）生成，唔讀取用戶相片。**唯一例外**：AI底圖生成功能（見下面「已完成」）經自己後端call圖像生成模型，輸入係量度數字+選項，唔係用戶相片。
2. **4個底部tab固定**：試裝／衣櫃／商城／日記，唔可以加減。身材/3D虛擬人/合身分析收埋喺「我」profile頁（撳header avatar入）。
3. **AI寵物名叫「湯圓」**，全App一致，浮動泡泡出現喺每一頁，支援文字+語音輸入。
4. **商城**而家已確認要由「UI prototype」升級做真正嘅B2B平台（見下面「下一階段要做」），唔再係純硬編碼。
5. **平台**：Flutter，部署到Web做預覽（用嚟自己睇效果，唔係最終上架方式）。

## 已完成嘅功能（喺Perplexity Computer度build好）

- 4-tab殼：試裝／衣櫃／商城／日記 + 湯圓浮動對話球 + 我頁面
- 全局狀態管理 + 本機persistence（localStorage/SharedPreferences）
- 身材量度真計算（BMI、WHR、頭身比等）、衣櫃上傳（3個來源）、試裝自動記錄
- 商城一鍵試裝（暫時硬編碼商品）
- 日記聯動、湯圓智能回覆（rule-based，未接LLM）+ 語音輸入
- 四大升級：多層試裝、衣服紋理、膚色/髮型揀選、湯圓季節建議/記喜好/打字動畫、衣櫃篩選搜尋統計、日記心情+相片、新手引導、深色模式持久化
- **AI底圖生成（最新完成）**：「我」頁「真實化底圖」卡，撳「生成底圖」會call後端 `backend/api_server.py`（FastAPI，跑喺port 8123），用 `POST /api/generate-base` 帶身材+膚色+髮型參數，經圖像生成模型（`nano_banana_pro`，因為 `gpt_image_2` 喺呢個環境權限被拒）生成9:16擬真模特兒相，返base64圖畀Flutter顯示+persist。已喺瀏覽器實測成功。

### 已知UI問題（未修，下一步可以順手改）
「真實化底圖」卡顯示真相時，容器係固定`height: 340`+`BoxFit.contain`，張9:16相兩側會露出粉橙色gradient底色，唔夾實際相片嘅米色影樓背景，睇落唔專業。建議改用`AspectRatio(aspectRatio: 9/16)` + `BoxFit.cover`令容器貼實相片形狀，見 `lib/screens/profile_screen.dart` 大約第378-434行。

## 下一階段要做（2026-08-30同用戶確認嘅新範圍）

用戶重新解釋咗完整產品願景（B2B商家上架 + B2C購買試裝 + 虛擬衣櫃 + 獨立日程規劃 + 湯圓根據衣櫃/商城做配搭同購買建議）。已確認3個關鍵決定：

1. **虛擬人樣貌**：維持手動揀選項，唔用真人相片 ✅（已符合現有設計，唔使改）
2. **商城商家上架**：即刻加入開發範圍（唔再係長遠功能）—— 建議分5階段：
   - 階段A：後端加SQLite資料庫 + `products`表 + 公開商品API `GET /api/products`
   - 階段B：加`merchants`表 + 簡單商家登入（email+密碼，token認證）+ 商家上架API `POST /api/merchant/products`
   - 階段C：簡單網頁版商家後台（HTML表單，唔係Flutter App內），畀商家用電腦上載商品
   - 階段D：Flutter商城頁改為fetch `/api/products`取代硬編碼列表
   - 階段E（可選，後期）：購買/訂單流程
   - **技術路線待確認**：建議沿用現有Python/FastAPI後端加SQLite（避免多開一套後端語言），但用戶對PHP+MySQL更熟，如果用戶想改用PHP做商家後台，兩個後端分開部署都得——問清楚先開工。
3. **日程/schedule**：獨立功能，同「日記」分開。但**擺法未確認**——因為4-tab結構固定，有兩個選項：(a) 「日記」tab入面加多一個sub-tab分頁；(b) 「我」頁加個獨立入口。開工前要同用戶確認。

## 代碼結構

- `lib/screens/` — 各頁面（試裝/衣櫃/商城/日記/我/profile_screen.dart等）
- `lib/state/app_state.dart` — 全局狀態 + persistence（localStorage keys: `fm_body`, `fm_wardrobe`, `fm_tryons`, `fm_diary`, `fm_chat`, `fm_base_image_at`, `fm_base_img`, `fm_skin`, `fm_hair`, `fm_dark`, `fm_onboarded`, `fm_likes`）
- `lib/services/api_base.dart`（+ `_stub.dart`/`_web.dart`）— 後端API base URL解析（web部署時讀`window.fmApiBase`）
- `lib/widgets/section_card.dart` — 共用UI組件（PrimaryButton等）
- `backend/api_server.py` — FastAPI後端，port 8123，現有endpoint：`GET /api/health`、`POST /api/generate-base`
- `docs/虛擬試裝App規劃文件.md` — 完整產品規劃（v1.0 + v2.0）

## 開發習慣（用戶背景）

用戶自評「coding能力較弱」，需要實際、一步步嘅指引，唔好一次過講太多。用戶熟：Java、PHP、C#、SQL，Android Studio、Visual Studio。Flutter/Dart對用戶嚟講相對新。用戶用繁體中文（帶廣東話口語）溝通，技術詞keep英文。

## 建議開場（如果用戶叫你讀呢份文件）

讀完之後，先簡短confirm你理解到嘅背景，然後問返用戶「商家後端想用Python定PHP」+「日程擺喺日記sub-tab定我頁」呢兩個未確認嘅決定，先開始寫code。
