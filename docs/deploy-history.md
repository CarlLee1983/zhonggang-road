# 部署紀錄

`gh-pages` 只保留最新一次部署，避免每次約 300 MB 的遊戲包累積在 Git 歷史裡。每次覆寫前，先把線上那筆部署的紀錄補到本檔最後。

需要較早的版本時，從紀錄中的 `main` 來源 SHA 重新匯出。下列原 commit 屬於 2026-12-23 清除的 `gh-pages` 歷史，已無法取回；內文提到「保留在歷史中」的分片也已一併清除。

## 2026-12-12 11:00 Publish 中港路 for GitHub Pages

原 commit `00e252ab2996b81e5fe3b90ac0579e1a3485c748`

Deploy the single-threaded Godot 4.8 Web build from e1d9283356842853f93d3e20553d1567d73b6a5f so the game runs without cross-origin isolation. Include engine, dependency and font notices.

Verified the PCK with Godot and played through the station to the plaza in Chrome.

## 2026-12-12 19:53 部署《中港直直挵》舊城風雲試玩版至 GitHub Pages

原 commit `70e157fb43a9fa00b353e519bdc4230d64de93dd`

讓玩家直接從公開網址試玩七站街戰、頭目、補給與動態配樂。採用 52863ba556c9c605b394c97aa644c8891a8262b7 的試玩匯出，含本機改名、自訂載入頁及重建字型。main 基準為 e1d9283356842853f93d3e20553d1567d73b6a5f。

已通過 Godot 4.8 PCK 啟動、Chrome 載入失敗重試及鍵盤操作。PCK SHA-256 68f9e0659ea5be966799b31cc7659a2d1e21fe7381324a41d15aaf3f09d99800。

## 2026-12-13 15:28 部署《中港直直挵》八章 30 站試玩版至 GitHub Pages

原 commit `91dcefc432c44b399c41958c4216e9abfbdf0589`

公開網站仍是舊城區版本。改用已合併的 Godot 4.8 單執行緒 Web 匯出，帶入四首 PeriTune 配樂、敵方地面預警和街戰美術，並在載入頁提供配樂署名與授權連結。

main 來源 1f87043bc5e94c75347c30952381107f0979d817
index.pck SHA-256 45076b95771cd64c8bf968c06ce4d4623f41021401152275ea7cd3368c291bdb

15 套遊戲測試和 46 支腳本編譯通過，確認包內 61 段現用音訊與署名。Chrome 測過載入失敗後重試、鍵盤戰鬥、切頁暫停、繼續和第一廣場轉場。12 個發布檔案逐一核對 SHA-256。

## 2026-12-13 19:55 部署《中港直直挵》街戰分波版至 GitHub Pages

原 commit `1eb74d3a202603b5fb47531da4ffee2f91f0f51a`

讓十二站的小怪分批出現、輪流攻擊。更新遊戲包與載入器的檔案大小，沿用已驗證的 Godot 4.8 引擎和授權檔。

main 來源 4faef466454f6725cce0a0ee59dc7b35b2cbc29c
index.pck SHA-256 97b2845c92ccf108f5464cd5bfcceaf835fe4afd26d6f4f174bc0077ef5e25b2

已通過 15 套測試及正式包 726 項路線檢查，並在桌面 Chrome 驗證載入重試、五波街戰、暫停與第一廣場轉場。

## 2026-12-13 22:32 部署《中港直直挵》v0.2.0 綠川機車賽與立體夜市

原 commit `31dde05d6280aa66a8a125a577ba6adb54936940`

讓玩家從綠川石椅進入兩圈彩蛋賽。更新遊戲資源包與網頁載入大小，沿用既有引擎與授權檔。

main 來源 a80d6ad2633d9b5ae1930b44d7cc354202b698a7

index.pck SHA-256 9cd61b4aa00b2feaa000d0b268c472f9c526ef2c099ea1bd03bdd790a424d433

通過 Godot 4.8 全套測試、兩圈夜市畫面與綠川往返測試，並在 Chrome 核對 Web 包與啟動流程。

## 2026-12-14 11:54 部署《中港直直挵》v0.3.0 蓄力突進拳與頭目戰升級

原 commit `169b2d79372697cb6799fa1e38e7492d3c08a34e`

更新遊戲資源包與載入大小，沿用相同 Godot 4.8 引擎及授權檔。

main 來源 4d7f42dfa60f837626816a8668fecbbdb4992872

index.pck SHA-256 b1f0fb4330746dee1fcb37c87ea16e0d125aaf7e0e54d9a54162dc9b76418a3c

原始碼通過 19 組測試，以 Chrome 驗證 Web 載入、繁中、鍵盤突進與失敗提示。

## 2026-12-14 14:08 部署《中港直直挵》v0.4.0 棒球隊全員出擊

原 commit `12ca2af041499fd7d0297736aaf22116f96bb31e`

main 來源 d9d2045f25b11faea79692858f4e8c41969243ba

更新遊戲資源包與載入大小。Web 實測能量累積、九人出擊、清場轉波、分頁暫停和失敗重試。

index.pck SHA-256 6f51e0a6e1714bf589700533741454811f09af1a9d256d79849cc382ffe43ba5

## 2026-12-14 14:27 補全《中港直直挵》GitHub Pages TDK、社群預覽圖與 Favicon

原 commit `7ae6a4a8abfd66e181ad5038ba04da71f882e282`

main 來源 46ebfcfa9e5e279debcafbf89cb17d268d4ed0ec

新增 Favicon（SVG / PNG / ICO / Apple Touch Icon）、1200x630 Open Graph 預覽圖，並於 index.html 補全 TDK、Canonical、Open Graph 與 Twitter Card 中繼資料。

index.pck SHA-256 0c61a2b3adeea2efc85ea2f95347f93ae88170514351ccca4f59f187953808c5

## 2026-12-14 14:44 部署《中港直直挵》v0.4.1 棒球隊 2D 像素重製

原 commit `466147edff8fbc2cf95ca9585c869b08b79fe851`

main 來源 d5342f7600c48d0642e52c8dc46454ee18fa6601

將九位棒球隊召喚角色由 3D 預渲染重製為 16-bit 2D 像素精靈圖集，統一與主角阿豪及街戰角色的視覺風格，並縮小資源包體積。

index.pck SHA-256 af2d2f84732d9a6737c438f829b9d1c83bd1654f2632731a4bc23f3ab89f1105

## 2026-12-16 13:57 部署中港直直挵的三欄存檔、隱藏結局與逢甲夜市彩蛋

原 commit `f8a6a74cd0636a91f92d1be024820909c6de4b64`

main 來源 222c1cf20c9c3959001fb4e7b456781d7fbca4ff

完整資源包已超過單檔限制，將 PCK 等分並依 SHA-256 命名，啟動時重組。保留舊 index.pck 供快取中的舊首頁使用。

index.pck SHA-256 abdae968f76558ff28a7c3ca5badfbc89094d6cbd109bb7b7c54280d3d752caa

Godot 4.8 通過 60 組測試與匯出後選單測試。Chrome 確認開局、分頁暫停、重載續玩、分頁鎖與載入失敗重試。

## 2026-12-18 12:16 部署《中港直直挵》第一章四段擴充、動作遮擋修正與車站尾聲配樂

原 commit `f008da7ecf4eac9576f7d6766fc371e3b0dd3170`

main 來源 46073128a0f8849ba99df3196a5ab0bc47f75825

完整資源包已超過單檔限制，將 PCK 等分為 3 片並依 SHA-256 命名，啟動時重組。保留舊 index.pck 供快取中的舊首頁使用。

index.pck SHA-256 c744df478de4c7298a38aaee3639600e7ce12301bedf692760bbb2a8ed55ef86

Godot 4.8 於 /tmp 隔離通過匯出後選單測試（0 failures、0 errors）與 30 項新增素材檢查（含車站尾聲五軌）。無頭 Chrome 確認載入、零 console 錯誤、分頁鎖與阻擋 index.js 後重試復原。

## 2026-12-20 15:36 發布八章街戰、台中故事與六秒爆氣強化

原 commit `5a6b3c3ee990bec879847be89133c340c5dcbb0a`

讓網頁版從台中舊站到港口能依街戰路段續玩，並在第一次寫入時
升級舊存檔。保留上一版載入器需要的三份分片和更早的單檔，
讓快取中的網頁仍找得到原本的資源。

遊戲來源 3e3acd4f53ee8e2e4a2b99bd3739f730d1b071d0
Godot 4.8 匯出 295,385,132 bytes，切成四份。
PCK SHA-256 6dab0dd924648b34943de9bcadc292007d51e33528af86fd368919454e112618

已核對分片重組與原始匯出檔、170 項必要資源、Chrome 跨版續玩、
分頁互斥、載入失敗重試、第一段 I 從集氣到解除，女鬼橋三組續玩、
WebKit 分頁保護及 Safari 26.5 實機開局、暫停和重整續玩。
遊戲來源已通過匯入及 82 套測試。

Refs #33

## 2026-12-21 07:09 發布台中八章故事、穩定鏡頭、蓄力穿拳和低血量補給

原 commit `f5888cefbdc507b5067b2baa26b7daacec010d73`

讓網頁玩家在短距離折返時保持街景穩定，沿路打穿成排小怪，
並在血量剩三成以下時取得補給。暫停時可重讀阿豪沿途的故事。
沿用遊戲網址、分頁鎖與存檔格式，保留兩版分片及更早的單檔，
供仍使用舊版首頁的玩家下載。

遊戲來源 54a6a890ab235f252027dd80926f2f688abf0508
Godot 4.8 單執行緒 Web 匯出 295,408,252 bytes，分為四份。
PCK SHA-256 02cbe157a857ba73133e7afe59fd516f8de3e435a74f0f9fd0c629bb8206f77c

原始碼通過匯入及 83 套測試，包含三種結局。已核對分片重組、
170 項匯出資源、Chrome 與 WebKit 開局、暫停、分頁互斥及續玩，
另以 Chrome 確認兩版存檔升級、備份輪替及下載失敗重試。

## 2026-12-21 07:41 在 /site/ 發布《中港直直挵》官網，保留原遊戲網址

原 commit `cd775a32fa28b6f1a8d66456dec4220ebdc64b88`

玩家可從台中舊站海報和實機短片認識玩法，沿著八章路線閱讀
在地故事與傳說。兩個遊玩入口都指向原站，保留既有存檔位置。

官網來源 main 230502205445c259da095ba149c5dbfbfad6dcde 的 web/site/。
直接沿用相同的 43 個檔案。已通過桌機與手機版面、影音、文化文章
及試招測試，逐檔確認遊戲的 29 個發布物件與 f5888cefbdc507b5067b2baa26b7daacec010d73 相同。

## 2026-12-21 12:39 發布 I 三段蓄力、半血與紅心警示、受擊回饋及街機接關

原 commit `c8ba04ed4b9344e32672221a9a2b40fdc475e43f`

讓玩家在阿豪身上看清蓄力、爆氣倒數與危急程度，倒地後可辨認
接關選項。保持原遊戲網址、存檔和分頁鎖，官網 site/ 不變。

遊戲來源 main e4bf895a66c734da340cd2f0a0e83caf4270dfa6
Godot 4.8 單執行緒 Web 匯出 295,424,356 bytes，分為四片。
PCK SHA-256 2a14a258795025cdbb091956602227c47be5973d8b7025c0c1a1b4ed8ce29676

共用現行版第三片，保留前兩版完整分片及更早的 index.pck。
為符合站台容量，移除 f008da7 已停用的三個分片，均保留在歷史中。
完成 85 項遊戲測試、174 項封裝資源檢查、分片重組、Chrome 與
WebKit 瀏覽器檢查，另以 Chrome 驗證兩版舊存檔和下載重試。

## 2026-12-21 17:08 發布手機橫向觸控遊玩與操作說明

原 commit `220798b1c4861a25476e7e2c071dea14140e94ac`

讓手機玩家從原網址選檔、戰鬥、暫停與接關。保留兩版分片與舊 index.pck，移除僅 5a6b3c3 使用的四片以符合站台容量。同步官網入口說明。

遊戲來源 main b2d4cde2fb1afb3219ac438ca6d493363dc16c45
Godot 4.8 Web PCK 295435384 bytes
SHA-256 77dfd41c36152bdd6b54374a17f83815da3a544188f04a2a66acfe8f26238461

驗證四片重組、174 項封裝資源、分片網站觸控選檔、雙指蓄拳及暫停。

## 2026-12-21 19:22 發布 Web 啟動與跨站記憶體優化

原 commit `06035c79a7ca1e01012328262f8e832110ed1ef0`

減少初次載入的貼圖與 PCK 副本，降低手機進入遊戲前的記憶體壓力。沿用一片相同資料，保留前兩版分片、舊 index.pck 與 site，移除僅 f5888ce 使用的三片。

遊戲來源 main b791c2119278fb7dba32058309a922ab9fb43cf9
Godot 4.8 Web PCK 295439096 bytes
SHA-256 3a73ceb79ca3f861b58f9baf911dc67794d644ce1e8567889ab471b3b30af525

已驗證四片重組、152 張相關貼圖、分片重試、雙指蓄力、暫停、分頁鎖及重載續玩。iPhone 15 實機待驗。

## 2026-12-21 20:47 同步官網入口及遊戲分享網址，保留舊入口

原 commit `213c36030fdc33e14dcee1000b7063615c1c9196`

配合 main 315986f20e2ce70e17af8515ebb719097d97e75c，讓玩家分享官網網址並可從舊入口續玩。核對官網 HTML 與來源相同，差異只含兩份 HTML，遊戲資源與儲存邏輯維持原版。

## 2026-12-23 16:54 發布阿豪出拳、踢擊、蓄力與受擊的表情

原 commit `d5beb1f52969071bd568c9fcce881763e6567e37`

讓網頁玩家看見咬牙、喊聲、大吼與吃痛的表情，必殺特寫同步更新。保留現行版分片與舊 index.pck，官網 site/ 不變。為符合站台容量，移除 220798b 與 c8ba04e 使用的七片，均保留在歷史中。

遊戲來源 main 3fbb753a95177a351ca7fce0452c636b933cef61
Godot 4.8 Web PCK 295486088 bytes
SHA-256 a4f849ef271249e459a09f0782e4768bbe8c31c427c3dab4dfd0956bd41c4cf7

87 項遊戲測試與 11 項 Web 測試通過。已驗證四片重組，以及 Chrome 開局、蓄力與衝拳畫面。

🤖 Generated with Claude Code

## 2026-12-23 18:05 發布阿豪出拳、踢擊、蓄力與受擊的表情

原 commit `c99c4f32f069b6be3e0872bdf2bdab4518aa4a25`

讓網頁玩家看見咬牙、喊聲、大吼與吃痛的表情，必殺特寫同步更新。保留現行版分片與舊 index.pck，官網 site/ 不變。為符合站台容量，已移除更早版本的分片。

遊戲來源 main 3fbb753a95177a351ca7fce0452c636b933cef61
Godot 4.8 Web PCK 295486088 bytes
SHA-256 a4f849ef271249e459a09f0782e4768bbe8c31c427c3dab4dfd0956bd41c4cf7

87 項遊戲測試與 11 項 Web 測試通過。已驗證四片重組，以及 Chrome 開局、蓄力與衝拳畫面。

本分支只保留最新部署，較早的部署紀錄見 main 的 docs/deploy-history.md。

🤖 Generated with Claude Code
