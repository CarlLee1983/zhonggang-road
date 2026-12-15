# Zhonggang Road 頭目逐格動作與 16-bit 像素特效實作指南

頭目使用右向本體圖集與像素技能特效。第五章的九格整身動作由 `tunghai_view.gd` 定位。下表的本體位於 `assets/bosses/`，特效位於 `assets/fx/`。

## 目前進度總覽

| Stage | 頭目 | 對應檔案 | 本體圖集 | 16-bit 像素特效 | 道具／掛點需求（`boss_visual_test.gd` 驗收） |
| --- | --- | --- | --- | --- | --- |
| 3 | 六角霸主 | `market_boss_fx.gd` | ✅ `assets/bosses/market_boss.png` | ✅ `market_vfx.png`、`market_vfx_heavy.png` | 無道具掛點 |
| 6 | 暴龍零號 | `museum_boss_fx.gd` | ✅ `museum_boss.png` | ✅ `museum_vfx.png` | 無道具掛點 |
| 9 | 西裝執行長 | `executive_boss_fx.gd` | ✅ `executive_boss.png` | ✅ `executive_vfx.png` | `boss-gear.png` `BRIEFCASE` 手部握持掛點 |
| 12 | 輪鞋飛燕 | `chapter_boss_fx.gd`（第 3 章） | ✅ `skater_boss.png` | ✅ `skater_vfx.png` | `SKATE` 地面掉落物 |
| 15 | 扳手師傅 | `chapter_boss_fx.gd`（第 4 章） | ✅ `mechanic_boss.png` | ✅ `mechanic_vfx.png` | `WRENCH` 手部握持掛點 + `TIRE` |
| 18 | 東海乳牛學長 | `chapter_boss_fx.gd`（第 5 章） | ✅ `tunghai_cow.png` | ✅ `boxer_vfx.png` | 牛鈴隨架防、低頭及蓄拳姿勢定位 |
| 21 | 山風之靈 | `chapter_boss_fx.gd`（第 6 章） | ✅ `wind_boss.png` | ✅ `spirit_vfx.png` | `warn` 時需有 `FEATHER` 掛點 |
| 24 | 梧棲船長 | `chapter_boss_fx.gd`（第 7 章） | ✅ `captain_boss.png` | ✅ `captain_vfx.png` | `OAR` 手部握持掛點 + `ANCHOR` |
| 27 | 失控吊櫃機 | `chapter_boss_fx.gd`（第 8 章） | ✅ `crane_boss.png` | ✅ `crane_vfx.png` | `BOOM` / `PISTON` / `HOOK` 關節掛點 |

---

## 一、頭目本體 16 格逐格圖集標準（`BossView` 管線）

- **共用程式**：`boss_view.gd`、`boss_fall.gd`、`assets/bosses/normalize_boss_sheets.py`
- **圖集規格**：
  - 總尺寸 `1440×1152`，`4×4` 網格，單格 `360×288`。
  - 所有格統一**朝右**繪製（程式翻轉由 `BossView` 與 `boss_fall.gd` 處理）。
  - 腳底基準點固定 `FEET = (176, 272)`。
  - 硬二值透明（`partial_alpha = 0`），調色盤上限 `MAX_PALETTE_COLORS = 96`。
- **16 格動作配置**（與 `boss_view.gd` 常數對應）：
  - `0..1`：`IDLE_A`、`IDLE_B`（待機呼吸）
  - `2..3`：`WINDUP_A`、`WINDUP_B`（出招蓄力／舉勢）
  - `4..11`：`WALK_START..WALK_START + WALK_COUNT - 1`（8 格完整步行循環；各關幀率見 `BossView.WALK_FPS`）
  - `12..13`：`STRIKE_A`、`STRIKE_B`（兩段攻擊判定姿勢）
  - `14`：`RECOVER`（收招／喘息破綻）
  - `15`：`HURT`（受擊／KO 擊飛姿勢，亦作為 `boss_fall.gd` 倒地輪廓來源）
- **新增頭目本體步驟**：
  1. 以 `assets/bosses/normalize_boss_sheets.py` 正規化原圖（設定該頭目的 `target-height`，並加上 `--print-fall-hull` 輸出 Frame 15 外框點）。
  2. 在 `boss_view.gd` 的 `SHEETS` 註冊 `stage -> preload("res://assets/bosses/<boss>.png")`，並在 `WALK_FPS` 設定步行幀率。
  3. 在 `boss_fall.gd` 的 `BODIES[stage]` 更新為 Frame 15 的輪廓座標，確認 `mirror` 使用 `Vector2(facing, 1)`。
  4. 在 `BossView.SOCKETS` 依格序填入右向圖相對腳底的手、鞋尖或吊臂軸心座標。更換圖集後要重算掛點與第 15 格倒地輪廓。
  5. 確認 `BossIntro` 過場保留 `elapsed <= 0.0` 防護（`main.gd` 在過場期間會傳入非正數 `pose_time` 給 `draw_chief`）。

---

## 二、16-bit Neo-Geo 風格技能特效圖集標準（`BossVfx` 管線）

為避免光滑向量線條／半透明漸層與主角及頭目像素畫產生風格落差，技能特效必須改採與人物同規的像素圖集：

- **共用程式與產生器**：
  - 執行期繪製：`boss_vfx.gd`（`BossVfx.draw(canvas, sheet, pos, frame, facing, angle := 0.0, scale_vec := Vector2.ONE, tint := Color.WHITE)`）
  - 產生器參考：`assets/fx/build_market_vfx.py`、`assets/fx/build_ch1_extra_vfx.py`
  - 已完成圖集：`assets/fx/market_vfx.png`、`assets/fx/market_vfx_heavy.png`、`assets/fx/museum_vfx.png`
- **像素畫布與放大規格**：
  - 在 `128×96` 的 **1× 藝術像素網格**繪製，再以 **`2× NEAREST`** 放大成 `256×192` 單格，拼為 `1024×768` 的 `4×4` 圖集（`project.godot` 的 `default_texture_filter=0` 搭配呈現清晰 `2×2` 整數像素塊）。
  - 單格軸心（pivot）：`(128, 96)`。
  - 外框描邊：1 art-px 深色墨線（如六角霸主用 `#1d1429`、暴龍零號用 `#171625`）。
  - 明暗層次：4 階賽璐珞陰影（cel shading）＋ `2×2` Bayer 抖動，且必須維持 **`partial_alpha == 0`**（硬二值透明，不可有半透明羽化邊）。
- **招式格位配置原則（每套圖集依招式階段分格，第 1 章範例）**：
  - `market_vfx.png`（8 色）：`0..3` `palms` 六角火氣衝擊、`4..7` `roundhouse` 迴旋踢焰弧、`8..11` `warn` 氣勁蓄力、`12..14` 塵煙、`15` 命中星芒。
  - `market_vfx_heavy.png`（8 色）：`0..3` `sidekick` 音爆錐與火舌、`4..7` `tornado` 龍捲風帶與 2.5D 六角風環、`8..11` `enrage` KOF 式烈焰氣場與六角波、`12` 暈眩星、`13` 汗滴、`14..15` 命中星芒。
  - `museum_vfx.png`（14 色）：`0..3` `tail` 尾擊揮掃與 `pounce` 三重爪痕、`4..7` `stomp` 震地柱與火山岩尖刺碎石、`8..11` 咆哮衝擊波／反應爐閃光／隕石火尾、`12..15` 液壓蒸氣／重型塵爆／骨金星芒。

---

- 第 3–8 章共用格位。0–3 為主要攻擊，4–7 為第二組招式，8–9 為蓄力，10 為收招暈眩，11 為命中，12–15 為暴怒。

## 三、已踩過的坑與必要規則

1. **不可更動 `draw_floor` / `_draw_craters` 的預警幾何與決定性**
   `tests/boss_visual_test.gd` 會比對同招式不同時間點（例如 `warn 0.21` 與 `warn 0.73`）的地板預警與 `palms` 的精確矩形邊界；修改視覺特效時，地板預警框與位置計算必須保持不變。
2. **不可刪除被 `main.gd` 跨模組讀取的調色盤常數**
   `main.gd` 直接讀取 `MarketFx.CRIMSON`（line 995）、`ChapterBossFx.PALETTES`（line 997）、`MuseumFx.EARTH`（line 999）與 `ExecutiveFx.VIOLET`（line 1001）；若移除會導致 `main.tscn` 解析失敗（例如 `boss_finish_test.gd` 失敗）。
3. **禁止用平滑向量多邊形或漸層線段畫頭目技能**
   `draw_polyline` / `draw_polygon` 光滑向量飄帶在像素場景下會明顯出戲；應一律以 1× 像素網格＋硬透明＋深色描邊生成圖集後交給 `BossVfx.draw` 繪製。
4. **新增 `.png` 或 `.gd` 後必先執行 `--headless --import`**
   未先匯入資源與 `.uid`/`.import` 時，測試或預覽會抓不到新圖集。
5. **視覺測試不可加 `--headless`**
   `boss_visual_test.gd`、`boss_finish_test.gd`、`hero_visual_test.gd`、`baseball_visual_test.gd`、`scenery_test.gd` 依賴 `RenderingServer.frame_post_draw`，必須在非 headless 模式執行；本流程的 `chapter_boss_test.gd`、`combat_test.gd` 與 `play_test.gd` 使用 `--headless`。

---

## 四、標準驗證流程

所有指令在 `/Users/carl/Dev/Carl/GameRepo/games/zhonggang-road` 執行（Godot 執行檔路徑：`/Users/carl/Library/Caches/zhonggang-4.8/Godot.app/Contents/MacOS/Godot`）：

```sh
GODOT="/Users/carl/Library/Caches/zhonggang-4.8/Godot.app/Contents/MacOS/Godot"

# 1. 新增貼圖或腳本後先更新匯入
"$GODOT" --headless --import

# 2. 產出實機截圖供目視檢查 + 驗證 9 位頭目全部姿勢與預警
BOSS_VISUAL_PREVIEW="/tmp/zhonggang-boss-preview" "$GODOT" --script tests/boss_visual_test.gd

# 3. 實機渲染視覺／過場測試（不可加 --headless）
"$GODOT" --script tests/boss_finish_test.gd
"$GODOT" --script tests/hero_visual_test.gd
"$GODOT" --script tests/baseball_visual_test.gd
"$GODOT" --script tests/scenery_test.gd

# 4. 無頭戰鬥與遊玩測試
"$GODOT" --headless --script tests/chapter_boss_test.gd
"$GODOT" --headless --script tests/combat_test.gd
"$GODOT" --headless --fixed-fps 60 --script tests/play_test.gd
```

同時檢查 `tests/boss_visual_test.gd` 中的多格步行、過場與左右對稱斷言，以及在實機截圖確認各招式 `warn`、`active`、`enrage`、`recover` 與腳色像素粒徑一致且無多餘背景框線。
