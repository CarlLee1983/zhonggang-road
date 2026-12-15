# 中港直直挵

[在瀏覽器遊玩](https://carllee1983.github.io/zhonggang-road/) · 桌面鍵盤操作，請等候遊戲畫面出現。

阿豪回到台中，阿凱卻沒來車站接他。跟著貨車留下的線索，從舊城區一路往西，找出讓港區機器失控的原因。

## 開始遊戲

在這台 Mac 上雙擊 Play.command。其他電腦可用 Godot 4.8 匯入 project.godot 後按 F5。遊戲內建[繁體中文字型子集](assets/fonts/README.md)。開場按移動或攻擊鍵就會開始。

| 操作 | 鍵盤 |
| --- | --- |
| 移動、調整前後站位 | WASD 或方向鍵 |
| 快拳、蓄力衝拳 | 點 J 出拳，按住 J 蓄力，全身亮起金光後放開 |
| 重踢 | K，可長按連踢 |
| 膝撞 | 地面點按 JK 或 KK |
| 迴旋踢 | 地面點按 JJK、JKK 或 KKK |
| 抓取 | 面對普通輕型小怪，靠近後點 L |
| 防禦 | 按住 Shift |
| 左右衝刺 | 快按兩下 A 或 ← 向左衝，快按兩下 D 或 → 向右衝 |
| 棒球隊大招「全員出擊！」 | 能量滿一條、場上有敵人時，點 I |
| 跳躍 | 空白鍵。對手出現驚嘆號時可以跳起閃避 |
| 逛攤位 | 靠近單車按 E，按 1～5 選購。E 或 Esc 離開 |
| 查看路線、暫停或繼續 | P 或 Esc。暫停時用 ↑、↓ 選音量，←、→ 調整 |
| 靜音或恢復聲音 | M |
| 略過頭目登場 | E |
| 戰敗後重試 | C，從本站第一波重打街戰，或立即再戰當前頭目 |
| 頭目戰敗後返回補給 | B，回到上一個補給點重新選購 |
| 接受援助 | 同場連敗三次後可按 E 滿血重試，該場受到傷害降低 15% |
| 從車站重新開始 | R，清除本輪進度 |

頭目登場時雙方都不能移動或攻擊，通關計時暫停。「FIGHT!」出現時就能出招，戰敗直接重試會跳過演出。

### 抓取與防禦

靠近後按 L 抓住前方的普通輕型小怪。抓住後可以放開 L，在 1.6 秒內點按下一招，畫面下方的金色倒數條會顯示剩餘時間。J 膝撞、K 踹飛、L 往前摔，按住身後的方向再點 L 就能背摔。菁英、重型敵人、機具和頭目無法抓取。

按住 Shift 會停下來防禦，正面一般攻擊只受一半傷害（無條件進位）。重型小怪的拳頭、推車衝撞、病床衝撞和地震能破防，背後來襲也擋不住。正面攻擊命中前 0.15 秒內開始防禦，可觸發完美防禦，連破防攻擊都能擋下。看到金色提示後，0.3 秒內可按 J、K 或 L 反擊，不必放開 Shift。

要快速接近或拉開距離，先放開 Shift，再快按兩下同一個左右方向鍵。兩次按下間隔需在 0.22 秒內，中間要放開。衝刺持續 0.25 秒，期間可避開攻擊。兩次衝刺至少相隔 0.55 秒。長按方向鍵只會走路。

### 地面連段

逐次點按，每一擊都要打出傷害才能接續。可以在命中後提早輸入下一鍵。揮空、被擋、受傷、發動全員出擊或等太久，就要重新起手。

| 按鍵 | 招式順序 |
| --- | --- |
| JJJ | 左直拳 → 右直拳 → 上勾拳 |
| JJK | 左直拳 → 右直拳 → 迴旋踢 |
| JKJ | 左直拳 → 膝撞 → 上勾拳 |
| JKK | 左直拳 → 膝撞 → 迴旋踢 |
| KJ | 重踢 → 右直拳 |
| KK | 重踢 → 膝撞 |
| KKK | 重踢 → 膝撞 → 迴旋踢 |

膝撞只把普通輕型小怪推開一小段，方便接下一擊。重踢起手會把敵人踢遠，收招時可以往前追。膝撞和[迴旋踢](assets/hero-spin-kick.png)都沿用重踢的基礎傷害（24 點）和收招時間。迴旋踢可將存活的普通輕型小怪踢飛最多 134 像素。重型敵人、菁英和頭目維持原有的受擊規則。

地面三連拳從每拳出手算起，最快分別在 0.35、0.40、0.65 秒後再出招，包含命中停頓。前兩拳命中後可以提早點按下一招。上勾拳後可以走位，等收招最後約 0.28 秒再點按，太早按的下一招會失效。

按住 J 會先出一記快拳，接著蓄力約 0.6 秒。蓄力時移速降到平常的 40%，仍可轉身和跳躍。蓄力時，青綠光絲會往後手聚集。蓄滿時會響起提示音，量表轉金，阿豪全身亮起金橘色光焰，走動和跳躍時也看得見。這時放開 J 就會朝面對的方向突進出拳，基礎傷害 45。貼身時直接命中，距離夠遠時最多衝 210 像素。突進途中仍會受傷。提早放開、受擊、改按 K 或暫停都會取消蓄力。衝拳後從左拳重新起手。

地面重踢從出腳算起，命中後最快 0.75 秒可再出招，揮空或被擋則需 0.85 秒。持續按住 K 會自動重複一般重踢。要接膝撞，請放開再點一下 K。連點多次只會接最後按的那一招。

阿豪每打傷一名敵人，血條下方就會亮一格。集滿 8 格變成一條金色能量，最多存兩條。能量可帶到下一站，重試時會回到進場時的存量。

點 I 消耗一條能量，使出「全員出擊！」。三名投手、四名打者與兩名重砲手從街道兩側跑入，和阿豪一起迎擊敵人。演出持續 2.5 秒，期間阿豪無敵，雙方的常規動作暫停。九人在第 1.65 秒同時命中，對每個目標只結算一次，不會回充能量。

- 場上普通敵人全部擊飛，清除飛行中的街戰攻擊。後續增援照常進場。
- 菁英受到 150 點傷害，存活時會被擊退並倒地。
- 頭目受到 150 點傷害，當前招式被中斷。演出結束後，存活的頭目會暈眩 3 秒，無法移動、還手或防禦。趁頭上星星還在轉時追擊，或再花一條能量重新施放。

街戰中，小怪和菁英出招前會先蓄力。留意拳頭、道具或機身上的閃光，趁對手出手前換線。

八章共有 30 站，包括 12 場街戰、9 個補給點與 9 位頭目。台中車站與第一廣場各七波，前兩章其餘街戰各五波，第三至第五章六波，第六至第八章八波。

往右走到地標後，街景會停住。交戰時可以在整個畫面內走位、換線和繞背。越過敵人後，記得轉身再打。同一波的後援至少間隔 1.2 秒才進場，場上最多兩隻，輪流出招。看到「背後增援」時要留意後方，如果緊貼左側，增援會改從右側進場。

清完一波，鏡頭恢復跟隨，GO → 會標出下一個地標。途中可以退回已清場的路段。最後一波清完後，跟著 GO → 往右走即可過站。

第一廣場第五波在霓虹街遇到音箱機與衝刺敵人，第六波到商場出口，最後在行人天橋迎戰霓虹音箱機與第一廣場扛霸子。

中華路夜市第一波先繞到末班蚵仔煎背後，避開正面棚架。第二波鐵板老董舉起鐵板時，留意背後趕來的端湯阿飛或散場驗票伯。第三、四波的叫號小妹抽出票就要出招。市場尾還有一台攤車和阿飛。

每站第一波清場得 $60、回復最多 5 HP。台中車站和第一廣場從第二波起，每三波一組，每波得 $20，依序回復最多 2、1、2 HP。其餘街戰從第二波起，每兩波一組，每波得 $30，依序回復最多 2 HP 和 3 HP。最後若剩單獨一波，獎勵與第一波相同。街戰通關額外得 $120、回復最多 10 HP，擊敗菁英另有 $50。

街戰失敗後重回本站第一波，保留同一輪敵人編排，還原進站時的金錢、能力與補給效果，生命至少回復至上限的 70%。

茄苳公園買的單場補給會用在科博館前廣場。廣場的木乃伊會甩出繃帶，看到抬手就上下換線。暴龍戰若按 B 回公園，必須再過一次廣場。三井 Outlet 的購物客會揮動提袋，留意兩側的輪鞋客，等他們滑過再反擊。

遇到廣三 SOGO 的搬運機時，上下移動可躲開紙箱。東海商圈第二波會遇到珍奶封膜機。看到封膜機壓板下降、噴口閃光時，可以往前貼近機身、上下換線，或在珍珠噴出前跳起。

頭目戰先看起手和地面提示，等攻擊落空再上前。遇到移動的震波，留意亮起的前緣。大招期間若出現薄荷綠波紋，就往那條安全帶移動。失控吊櫃機有三個階段，後期加入雙貨櫃夾擊和失控輸送帶。

補給可跳過，抵達補給點時生命不足七成即回復至七成。擊敗頭目立即得 $300、回復最多 30 HP。立即再戰會回到頭目進場時的生命、金錢、能力與補給效果。返回補給點會回滿生命，還原購物前的現金、能力、購買紀錄與消耗品，可重新選購。同一場連敗三次後可接受援助，滿血再戰且當場減傷 15%。

| 餐點 | 價格 | 效果 |
| --- | ---: | --- |
| 珍珠奶茶 | 90 | 最多恢復 40 HP，滿血不扣款 |
| 雞排便當 | 240 | 生命上限增加 15 並補滿，每章一次 |
| 辣味鹽酥雞 | 320 | 拳擊和踢擊的基礎傷害各增加 3，每章一次 |
| 大腸包小腸 | 150 | 下一場戰鬥受到的傷害降低 20%，本站一次 |
| 台中太陽餅 | 180 | 下一場戰鬥造成的傷害提高 20%，本站一次 |

兩種戰術小吃可以同時生效，立即再戰會保留效果，通關後用完。

擊敗失控吊櫃機後可查看通關時間、擊敗敵人數、死亡次數和剩餘金錢。通關時間包含探索、補給與劇情。失敗挑戰另計，暫停及等待重試的時間不計。按 R 從台中車站再出發，會清除本輪成績與成長，並重新抽選沿途的敵人編排。關閉遊戲後不會存檔。

## 綠川彩蛋《雙十路，輸的請紅茶》

第一章第 3 站綠川，往左走到石椅的底片旁，落地按 E 進入。往右走可以照常買補給、前往第二市場。彩蛋期間主線計時暫停，離開後回到原地，不花錢、不扣血、不消耗補給。

四車跑兩圈，每圈 2.16 公里。按住 J 起跑及催油，←、→ 或 A、D 轉向，K 煞車。彎中按住方向與 Shift 甩尾，維持 Shift 時可調整方向。冒藍火後放開 Shift 會加速，等到橘火再放能衝更久。起跑有半杯紅茶，乾淨過彎再加半杯，滿杯按空白鍵衝刺。

| 路段 | 觀察重點 |
| --- | --- |
| 雙十路 | 紅茶店前起跑，在高架橋下熟悉左右彎，最後回來搶終點內線。 |
| 中清路 | 長直線的施工錐左右錯開。注意上方的障礙方位與距離，提早換線，再接匝道彎。 |
| 水湳機場 | 沿跑道燈看清行李車的位置，繞開後找黃色箭頭加速帶。 |
| 中華路夜市 | 穿過立體燈籠與騎樓街屋，在兩個反向彎間留意紅白橫紋，閃開鹽酥雞、糖葫蘆和烤玉米攤車。 |

擦撞會減速，可以繼續追。P 或 Esc 暫停及繼續，M 靜音，V 切換減少動態。完賽按 C 重賽，第一名可按 E 看紀念底片。未暫停時按 B 隨時回綠川。拿過第一名後，再到石椅按 E 就能重看底片或按 C 重賽。按 R 仍會從台中車站重開整輪，清除本輪紀念。

本關以 1995 年的雙十路紅茶店與車隊記憶、舊中清路的交通及水湳機場為靈感。地點的串接、障礙與比賽是遊戲虛構。[攝影者的雙十路記述](https://www.flickr.com/photos/httpwwwtsaimtcomphotos/albums/72157632227566905/)與[台中市政府的機場聯外道路紀錄](https://www.taichung.gov.tw/8868/8872/9962/921186)提供時代背景。

## 八章路線

| 章節 | 地點 | 頭目 |
| --- | --- | --- |
| 舊城風雲 | 台中車站、第一廣場、綠川、第二市場、中華路夜市、茄苳公園、科博館前廣場、科博館 | 六角霸主、暴龍零號 |
| 不夜商圈 | 廣三 SOGO、頂何厝、市政府 | 西裝執行長 |
| 七期暗潮 | 新光三越、大遠百、秋紅谷 | 輪鞋飛燕 |
| 朝馬暴走 | 朝馬轉運站、朝馬路口、台中交流道 | 扳手師傅 |
| 東海夜行 | 澄清醫院、台中榮總、東海大學 | 蒙面拳師 |
| 大肚山之巔 | 東海商圈、都會公園、大肚山 | 山風之靈 |
| 海線狂潮 | 靜宜大學、沙鹿老街、梧棲 | 梧棲船長 |
| 港口決戰 | 三井Outlet、台中港入口、海港倉庫、貨櫃碼頭 | 失控吊櫃機 |

本作以現代台灣大道為靈感，沿用「中港路」作為遊戲路名。場景、距離、地標和角色均經過改編。

## 驗證

從本目錄執行。將 godot 換成 Godot 4.8 執行檔。各測試應回傳 0，印出測試結果，且沒有腳本錯誤。主角、小怪、頭目與街景的畫面測試需要圖形視窗。街景測試會檢查科博館前廣場和第三至八章共 20 站的畫面與街道折返。全程鍵盤測試分別採用不購物、選擇性購物、買齊永久升級三種玩法。鏡頭測試列出三種更新頻率下的最低畫面速度和鏡頭位移。

```sh
godot --headless --import
godot --headless --script tests/camera_test.gd
godot --headless --script tests/route_test.gd
godot --headless --script tests/race_test.gd
godot --headless --fixed-fps 60 --script tests/race_entry_test.gd
godot --headless --script tests/race_audio_test.gd
godot --mute-audio --script tests/race_visual_test.gd
godot --headless --script tests/combat_test.gd
godot --headless --script tests/baseball_test.gd
godot --headless --script tests/combo_test.gd
godot --headless --fixed-fps 60 --script tests/combo_input_test.gd
godot --headless --script tests/music_test.gd
godot --headless --script tests/font_test.gd
godot --headless --script tests/chapter_boss_test.gd
godot --headless --fixed-fps 60 --script tests/ending_test.gd
godot --mute-audio --script tests/scenery_test.gd
godot --mute-audio --script tests/hero_visual_test.gd
godot --mute-audio --script tests/mob_visual_test.gd
godot --mute-audio --script tests/boss_visual_test.gd
godot --mute-audio --script tests/baseball_visual_test.gd
godot --headless --fixed-fps 60 --script tests/play_test.gd
godot --path .
```

開發版在終端機以 `[station]` 記錄各站街戰開場、遭遇、清場、出口及戰敗。有效時間包含戰鬥與前進至新路段的時間，停留、折返及重試各自記錄。

route.gd 的 ORDER 決定行進順序，STOPS 以固定站點編號索引地點與台詞。combat.gd 掌管戰鬥、補給、重試和進度。main.gd 負責輸入、鏡頭、角色與介面。美術素材與生成提示詞位於 assets。

## 阿豪的角色與打擊回饋

阿豪的地面第一拳使用[六格左直拳圖集](assets/hero-jab.png)，依序播放預備、蓄力、出拳、伸直、收拳和回防。地面第二拳使用[八格右直拳圖集](assets/hero-cross.png)，沉肩、轉腰後出拳。兩拳命中時，傷害和音效維持原時機，火花在手臂伸直時（約 50 毫秒後）出現。地面第三拳使用[十二格上勾拳圖集](assets/hero-hook.png)，第七格開始出現[向上的橘色碎光](assets/fx/hero-hook-hit.png)與短暫震屏。跳躍中按 J 打出的第一拳使用[八格空中直拳](assets/hero-air-jab.png)，收膝轉肩後斜向下出拳。命中時，[金橘碎光](assets/fx/hero-air-jab-hit.png)在第 4 格從拳端散開。第一拳命中後，在空中接 J 會以[八格空中右直拳](assets/hero-air-cross.png)轉肩向前出拳，第 4 格從拳端散出[右直拳碎光](assets/fx/hero-cross-hit.png)。第二拳命中後，在空中再按 J 會收膝轉腰，接[十二格空中上勾拳](assets/hero-air-hook.png)。命中時，第 6 格帶起弧光，第 7 格從拳端散出橘色碎光並短暫震屏。三拳落地時都會接續相同進度的地面拳姿。其他原有動作沿用[戰鬥動作圖集](assets/hero-actions.png)與 [16 格跑步圖集](assets/hero-run.png)。

連續命中的前兩拳分別有白色火花和[金橘色像素碎光](assets/fx/hero-cross-hit.png)，上勾拳有向上爆開的橘色弧光。地面命中停頓依序以 30、30、50、60、90 毫秒為目標，依物理更新頻率取整。最後一擊清場後仍可立即移動。

[十二格地面蓄力衝拳](assets/hero-charge.png)從沉肩蓄力到蹬地前衝，再收拳回防。按住 J 移動時，阿豪會抬高重心，依實際移動距離切換[八格蓄力步伐](assets/hero-charge-walk.png)，停穩後回到原地蓄力姿勢。[聚光](assets/fx/hero-charge-gather.png)在蓄滿後轉為金橘色，衝刺時的殘影和[拳風](assets/fx/hero-charge-trail.png)依實際距離縮短。貼身出拳省略前衝，命中時[碎光](assets/fx/hero-charge-hit.png)從拳端向前散開。

蓄力時起跳，阿豪會收膝引拳，聚光跟著拳頭移動。蓄滿後在空中放開 J，會以[十二格空中蓄力衝拳](assets/hero-air-charge.png)俯身前衝，雙腿向後伸展。殘影沿跳躍軌跡展開，落地時接續相同進度的地面衝拳。

[地面重踢](assets/hero-kick.png)和[跳躍飛踢](assets/hero-air-kick.png)各有十二格。地面踢先提膝再向上踢，飛踢則收起後腿向前蹬出。兩招命中時都在第七格伸腿時出現[金橘色碎光](assets/fx/hero-kick-hit.png)，分別向前上方和前下方散開。傷害與音效維持原時機。

## 棒球隊角色與動畫

九位棒球隊員（`assets/baseball/*.png`）為 16-bit 街機像素風 4×4（16 格、單格 304×240、總圖 1216×960、腳底錨點 `(144, 224)`）透明精靈圖集，與主角阿豪及街戰人形敵人統一比例、粗黑描線與三段賽璐珞色階。

生成原圖後，執行以下腳本進行純色去背、智慧切格、2× 像素化與 96 色調色盤正規化，再透過匯入與視覺測試驗證：

```sh
python3 assets/baseball/normalize_sheets.py --input <raw.png> --output assets/baseball/<name>.png --target-height <px>
godot --headless --import
godot --mute-audio --disable-vsync --script tests/baseball_visual_test.gd
```

## 配樂與音效

街戰、補給和頭目戰使用 PeriTune（Sei Mutsuki）的四首配樂。詳見[曲目、來源與改編說明](assets/audio/peritune/CREDITS.txt)及 [CC BY 4.0 授權](https://creativecommons.org/licenses/by/4.0/deed.zh-hant)。

| 場景 | 曲目 | 速度 |
| --- | --- | --- |
| 台中車站、第一廣場、科博館前廣場、朝馬轉運站、澄清醫院、靜宜大學 | Battle_Fun | 保留原調，185 降至 148 BPM |
| 中華路夜市、廣三 SOGO、新光三越、東海商圈、三井 Outlet、台中港入口 | Cyberpunk_City | 138 BPM |
| 九個補給點 | Chinatown | 132 BPM |
| 九場頭目戰 | Rapid5 | 180 BPM |

`sound.gd` 依站點切換環境音與起始樂句。街戰與頭目戰的主曲、打擊重音及低血量心跳同步循環，增援或變階段時不重頭播放。貨櫃碼頭第三階段會短暫響起車站旋律。保留各頭目的進場與勝利短曲、結局曲和尾奏。

四首配樂及配套音軌放在 `assets/audio/peritune/`，可直接匯入。以下 Python 3 與 FFmpeg 腳本重建原有環境音、短曲、結局和最初的合成配樂，會保留這個目錄。執行 `python3 assets/audio/render_station.py` 重建第一章八站音軌（含 `museum_plaza`），或加上素材前綴（例如 `market`）只重建單站。不夜商圈的三站使用 `python3 assets/audio/render_night_district.py`，可指定 `sogo`、`dinghe` 或 `executive`。第三至八章請用 `python3 assets/audio/render_west.py`，可指定單站檔名前綴（如 `outlet`）或 `ending` 重建結局曲和尾奏。

## GitHub Pages

原始碼在 main，公開網站使用 gh-pages 分支根目錄。請使用 Godot 4.8 stable 與對應的 Web 匯出範本。網頁使用單執行緒與 WebGL 2，建議使用桌面瀏覽器。

```sh
mkdir -p build/web
godot --headless --import
godot --headless --export-release Web build/web/index.html
godot --headless --main-pack build/web/index.pck --quit-after 300
cp assets/fonts/OFL.txt build/web/
cp assets/audio/peritune/CREDITS.txt build/web/music-credits.txt
cp web/favicon.ico web/favicon.svg web/favicon-16x16.png web/favicon-32x32.png web/apple-touch-icon.png web/og-image.png build/web/
git show origin/gh-pages:GODOT-LICENSE.txt > build/web/GODOT-LICENSE.txt
git show origin/gh-pages:GODOT-COPYRIGHT.txt > build/web/GODOT-COPYRIGHT.txt
touch build/web/.nojekyll
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

載入畫面使用 `web_shell.html` 內嵌的「中港直直挵」向量字標，並附上配樂署名與授權連結；TDK、Open Graph 與 Twitter Card 中繼資料同樣維護於 `web_shell.html`，Favicon 與社群預覽圖資產位於 `web/`。Web 匯出會略過已由 PeriTune 配樂取代的舊合成分軌，原始音檔仍保留在專案中。

在瀏覽器開啟 http://127.0.0.1:8080/，確認載入進度、繁中、鍵盤和轉場。車站音樂在首次遊戲操作後啟動，切換分頁會暫停，返回後按 P 繼續。暫時阻擋 `index.js` 後重新整理，應顯示失敗提示。解除阻擋並重試應能進入遊戲。

發布時以測過的 `build/web` 內容更新 `gh-pages`。沿用舊站的授權檔前，確認匯出範本版本相同。更換引擎時同步更新 [Godot 授權](https://github.com/godotengine/godot/blob/4.8-stable/LICENSE.txt)與[第三方聲明](https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt)。在部署提交中記錄 `main` 的來源 SHA。推送 `main` 不會自行更新網站。
