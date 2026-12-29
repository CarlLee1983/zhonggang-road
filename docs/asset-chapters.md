# Web 版素材用途與載入時機

以下行號、預載數與初始化行為以拆包前的 `4948815` 為準。拆包後的差異和驗證方式見文末。

[逐檔清單](../tools/asset_chapters.json.txt)以原始路徑為鍵，內容是 JSON，保留文字檔副檔名以免匯出成遊戲資源。陣列列出可能使用該檔案的流程。數字代表章節，`core` 包括標題、存檔、收藏、逢甲彩蛋、全域設定與授權，`shared` 代表各章共用的遊戲系統，`ending` 包括港口結局、幽靈船戰鬥及後續結局。多個標記仍只計一份容量。共用系統另有明確的選單或結局引用時也列出該用途。

本機 Web 包（295,487,112 bytes）依內嵌匯入對照還原後，`assets/` 下扣除 `.import` 中繼資料的 402 個來源與清單完全一致。包含 250 PNG、136 OGG、11 WAV、1 TTF、2 個 shader 及 2 份授權文字。`export_presets.cfg:7–9` 排除 13 張舊圖與 64 條舊音軌，僅指定收錄 OFL、PeriTune CREDITS。生成腳本、提示詞、其他說明及 UID 不在此表。從遊戲根目錄可重查：

```sh
pnpm node tools/pack_inventory.mjs build/web/index.pck tools/asset_chapters.json.txt
```

這是程式引用盤點，不能直接當分包清單。共用戰鬥、隊員、掉落物、街戰音效及替代顯示路徑採保守標記。實際觸發取決於波次、隊伍、存檔、血量和分支。尚未從各自獨立的資源包驗證每條路徑。

## 章節與動態路徑

依 `route.gd:15–29,143–150` 的行進順序與站號對照。第 1 章科博館前廣場、第 5 章女鬼橋及第 8 章三井 Outlet 的站號分別為 28、30、29。

| 章 | 站號（行進順序） | 區域街景動態站號 | 音檔前綴 |
|---|---|---|---|
| 1 | 0、1、2、3、4、5、28、6 | 無，28 用科博館街景 | station、plaza、river、market、night_market、park、museum_plaza、museum |
| 2 | 7、8、9 | 7 | sogo、dinghe、executive |
| 3 | 10、11、12 | 10 | mitsukoshi、top_city、skater |
| 4 | 13、14、15 | 13 | chaoma、chaoma_crossing、mechanic |
| 5 | 16、17、30、18 | 16 | chengching、veterans、bridge（環境音借用 tunghai_market）、boxer |
| 6 | 19、20、21 | 19 | tunghai_market、metropolitan、wind_spirit |
| 7 | 22、23、24 | 22 | providence、shalu、captain |
| 8 | 29、25、26、27 | 29、25 | outlet、port_gate、warehouse、crane |

- 根目錄遊戲腳本內有 210 個不同的完整素材路徑，其中 77 個出現在 `preload("res://assets/…")`。另有 48 個站號組圖路徑、142 個動態音檔路徑及兩份授權文字。掃描完整字串會漏掉後三組。
- `station.gd:5`、`district_textures.gd:3–13,28–67`、`district_scenery.gd:67–95` 用上表八個動態站號各展開六檔。每站有 `streets/stage-%d-{2,3,4}.png`、`props/errand_%d.png`、`characters/guardian_%d.png` 及其 `_fall.png`。街景第 2 圖也提供路面。後兩圖與任務、守關圖會在波次間逐幀準備，必要時直接載入。快取隨站號或模式改變清空（`main.gd:1738–1766`）。
- `sound.gd:10–44,325–364` 用站名查譜，組出 `audio/peritune/%s.ogg` 與 `audio/%s_%s.ogg`。共 11 條 PeriTune 音軌（含 crane_reprise）、30 條環境音、9 組頭目 intro／victory、2 條 ending、72 條守關分軌。另有 `station_foley/%s.wav` 九條動態音效。兩條 PA 和逢甲三條音軌有完整靜態路徑。

## 啟動時就會碰到的依賴

- `main.gd:11–23,88–99,204–223` 連到音效、結局、字型及 shader。角色動作（`hero_view.gd:5–38`）、棒球隊（`baseball_view.gd:7–20`）、車站四張街景（`station_view.gd:33–38`）等已靜態預載。另有啟動時的同步讀圖與裁切（`station_porter_view.gd:31–32`、`station_cels.gd:35–37`、`station_view.gd:338–345`、`old_city_view.gd:68`、`throw_fx.gd:39–40`）。
- `sound.gd:146–170,244–251,325–356` 在初始化時先建好所有站的配樂、環境音、頭目進場與勝利音樂，還會讀取港口變奏、結局曲及尾奏。動態組檔名仍會在啟動時讀取。守關分軌則在波數達 12 且站名列於 `FINALE_TRIM_DB` 時才準備，每站六條（`sound.gd:578–596`）。其他戰鬥音效也有程式合成部分（`sound.gd:220–244`），不佔獨立音檔。
- 標題使用車站街景、交通圖、station 音樂及環境音（`main.gd:237–238,1745–1753`、`station_view.gd:286–292,319–335`）。存檔及紀錄使用 fighters 頭像。已解鎖的紀錄縮圖會讀取 harbor-dawn、ghost-ship/sea 和 end（`start_menu.gd:295,407–414`）。逢甲玩法由選單進入，配樂與人聲見 `sound.gd:430–436,525–529`。驗證啟動須涵蓋有紀錄的舊存檔。

## 容易漏掉的跨章引用

- 科博館前廣場和 Outlet 共用 museum-outlet；地標圖依站號整除 4 取圖，district1、2、4、5 分別跨 2–3、3–4、6–7、7–8 章（`district_view.gd:15–35,136–149,258–265`）。綠川競速另用 race 目錄及 props/road、fixtures（`main.gd:1437–1460`、`race_view.gd:8–11`、`race_scenery.gd:6–10`）。
- 區域敵人按波次、種類與招式選圖（`district_streets.gd:5–177`、`station.gd:308–324,443–459`、`old_city_view.gd:14–18`、`local_humans_view.gd:80–93`）。例如第 2、3、4、7、8 章的 guard 會用 seventh_people。第 1、7 章共用 museum_vfx。第 3、6 章共用 spirit_vfx（`chapter_boss_fx.gd:17–22`）。低血量掉落的補血籃會用 port_extras（`combat.gd:2233–2256`、`district_prop_view.gd:11–12,56–61`）。各章街道路面會觸發 station_foley 腳步（`main.gd:939–954,1029–1033,1291–1299`）。
- 第 1 章第一廣場倒影就要用幽靈船海景（`station_view.gd:440–452`）。港口演出重用第 8 章街景、逃跑角色與道具（`ending_view.gd:7–11,66–80`）。幽靈船重用前八章頭目、舞者、線索和主角圖（`ghost_enemy.gd:5,21–22`、`ghost_view.gd:12–27,134`、`ghost_ending.gd:47–49`）。
- 幽靈船依房間沿用第 8 章 outlet 或 boss 音樂（`main.gd:346–352`）。勝利先播 crane_victory，再接 ending_score 和 ending_coda（`sound.gd:531–534`）。即使從結局存檔直接進入，也要能取得這些跨章資源。

## 離線分包原型

從遊戲根目錄照 README 先匯入並匯出 Web。保留原始 `index.pck`。工具只接受 Godot 4.8 的獨立、未加密 Web PCK v4，目的目錄必須尚未存在。下列命令使用全新的暫存目錄，避免專案原始檔掩蓋缺件。

```sh
pnpm node --test tests/pack_inventory.test.mjs tests/chapter_packs.test.mjs
godot --headless --script tests/audio_pack_loading_test.gd
root="$PWD"
work=$(mktemp -d)
packs="$work/packs"
pnpm node tools/chapter_packs.mjs build/web/index.pck "$packs" &&
(
  cd "$work" || exit 1
  set -e
  godot --headless --main-pack "$packs/core.pck" --script "$root/tests/chapter_packs_test.gd" -- "$packs" "$root/tools/asset_chapters.json.txt" &&
  godot --headless --main-pack "$packs/core.pck" --script "$root/tests/audio_pack_loading_test.gd" -- "$packs"
  godot --headless --fixed-fps 60 --main-pack "$packs/core.pck" --script "$root/tests/isolated_pack_test.gd" -- "$packs"
  for name in chapter_01 chapter_02 chapter_03 chapter_04 chapter_05 chapter_06 chapter_07 chapter_08 ending; do
    godot --mute-audio --fixed-fps 60 --main-pack "$packs/core.pck" --script "$root/tests/isolated_pack_test.gd" -- "$packs" "$name"
  done
)
```

逐筆保留原路徑、內容、大小、MD5 欄位與旗標，改寫位移與目錄，寫完讀回核對。匯入檔和其 `.import` 同包。先套用[細分包清單](../tools/pack_overrides.json.txt)，其餘含 core 標記者進核心包，腳本、UID 快取與原有的 docs/impact-reference.png 也在核心包。標記 shared 或含第一章的跨章檔進 shared，僅後續章節共用的 29 項素材進 late_shared。單一章節或結局自成一包。新增素材須同步更新用途表。這組命令只驗證 PCK。要讓網頁使用 16 個包，請照 README 的 `--chapters` 流程產生分片與清單。

Godot 應列出 `Chapter packs: 402 assets and main scene loaded` 和 `Audio packs: station, SOGO, crane, ending and chapter release passed`。音訊測試用正常時鐘，固定幀率可能在音訊執行緒釋放播放物件前就檢查快取。逐章測試各自啟動新程序，確認 31 站和六個幽靈船房間可以續玩。另檢查輸出無 SCRIPT ERROR 或 ERROR，單看退出碼可能漏掉相依腳本編譯失敗。

## 車站、第一章後段與選單

[用途表](../tools/asset_chapters.json.txt)記錄素材由哪些章節使用。[細分包清單](../tools/pack_overrides.json.txt)另列出 102 個需要調整下載時機的檔案。修改清單時，同步檢查 [Godot 的掛載依賴](../chapter_loader.gd)與實際使用點。完整包不經此流程。

| 包 | 內容與載入時機 |
|---|---|
| chapter_01 | 新遊戲或續玩第一章時載入。包含車站和舊城共用角色。 |
| deferred | 第一廣場至科博館的專用圖片與音效，含競速。車站開始操作後，與 city、records 一起預載。 |
| city | 第一章後段及後續章節共用的配樂與街景。從第二章以後或結局直達時，與 late_shared 一起載入。 |
| records | 進入已有結局的破關紀錄、第一廣場倒影及結局所需的三張圖。空白紀錄不下載。 |
| egg | 開啟台中彩蛋才載入的逢甲圖片。靜態預載音檔仍在核心包。 |

從車站離開時先保存第一廣場入口。若預載未完成，網頁顯示進度，可在失敗後重試。重新整理後由存檔所在站決定所需包，命中有效快取時不重抓。測試時確認第一章後段續玩不必重打車站，後續章節不要求下載 chapter_01 或 deferred。

## 分章啟動與釋放

Web release 範本拒絕以命令列指定場景。專案從 `chapter_boot.tscn` 啟動，分章版先掛載 shared 再載入主場景，完整包直接進主場景。第一章街景等由 DistrictTextures 按需讀取，離開車站清除裁切圖。後續區域才需要的街景與貨物也改在繪製時讀取。`chapter_loader.gd` 在章末預載、過站或選檔時掛載所需包。每包同一頁只掛一次，第二章以後與結局共用 late_shared。

音訊按站準備。切換場景時釋放上一站的配樂與環境音引用，同場重試沿用原本的混音。播放器保留仍在淡出的聲音與勝利短曲，跨章再清除廣播和共用音效引用。港口變奏也供幽靈船使用。網頁複製分片至 Godot 虛擬檔案系統後，支援 transfer 的瀏覽器會解除下載緩衝區。掛載的 PCK 仍留在該分頁內。Cache Storage 儲存已驗證分片，與 IndexedDB 存檔分開。
