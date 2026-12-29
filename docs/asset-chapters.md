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
- 區域敵人按波次、種類與招式選圖（`district_streets.gd:5–177`、`station.gd:308–324,443–459`、`old_city_view.gd:14–18`、`local_humans_view.gd:80–93`）。例如第 2、3、4、7、8 章的 guard 會用 seventh_people。第 3、6 章共用 spirit_vfx（`chapter_boss_fx.gd:17–22`）。低血量掉落的補血籃會用 port_extras（`combat.gd:2233–2256`、`district_prop_view.gd:11–12,56–61`）。各章街道路面會觸發 station_foley 腳步（`main.gd:939–954,1029–1033,1291–1299`）。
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
  cd "$work" &&
  godot --headless --main-pack "$packs/core.pck" --script "$root/tests/chapter_packs_test.gd" -- "$packs" "$root/tools/asset_chapters.json.txt" &&
  godot --headless --main-pack "$packs/core.pck" --script "$root/tests/audio_pack_loading_test.gd" -- "$packs"
)
```

逐筆保留原路徑、內容、大小、MD5 欄位與旗標，改寫位移與目錄，寫完讀回核對。匯入檔和其 `.import` 同包。含 core 標記者優先進核心包，腳本、UID 快取與原有的 docs/impact-reference.png 也在核心包。其餘共用或跨章檔進 shared，單一章節或結局自成一包。新增素材須同步更新用途表。匯出結果只供本機驗證，不會改動載入頁或取代現行發布用的四分片。

Godot 應列出 `Chapter packs: 402 assets and main scene loaded` 和 `Audio packs: station, SOGO, crane and ending passed`。同時檢查輸出無 SCRIPT ERROR 或 ERROR。單看退出碼可能漏掉相依腳本編譯失敗。前者按順序累積掛載，檢查過早可見及資源讀取，無法證明每章可獨立續玩。

現在 `pearl_sealer_view.gd` 和 `executive_boss_fx.gd` 透過 DistrictTextures 在繪製時取圖。`sound.gd` 在各站首次播放前準備配樂、環境音及頭目音訊，勝利時才讀結局曲與尾奏。完整安裝保留原先的港口變奏預備行為。分包版在尚未掛載第八章時延至吊櫃機登場才取用。各站音源仍會留在快取，記憶體釋放另依 P2 驗證。
