# Agent PR：Colonist 心理崩潰、休息完成、死亡與開局殖民者（AI_LOG_B #47、#48）

- 日期：2026-12-20
- 工具：Claude Code，模型：Claude Opus 5.5
- 分支：test/colonist-collapse
- 人寫測試：`e25ee2d`（TC-COL-16 與 `ColonistFactory` 骨架）
- agent 寫的測試：`3d196b7`（TC-COL-21、22、23 的 Colonist 部分，session 1）
- agent 實作：`77a78e7`（session 3）
- PR：待開啟

本 PR 用了三個 Claude Code session：session 1 只寫測試；session 2 做實作時電腦卡在進入睡眠的途中、強制重開，改到一半的 `src/colonist/` 以 `git restore` 捨棄，沒有留下任何內容；session 3 是全新的 session，重新貼同一份實作 prompt。寫測試和實作刻意用不同 session，實作的 agent 看不到測試是怎麼寫出來的。

## Session 1：起草測試

### Prompt

```text
你在 Godot 4.7.2（GDScript、gdUnit4 6.2.2）專案 group-waterfall 中工作，目前分支是 test/colonist-collapse。這是軟體工程課的 Waterfall + AI 期末專題。這次你只負責「寫測試」，不寫實作。

## 任務
依 STS 的 TC-COL-21、22、23，在 tests/agent/unit/colonist/colonist_collapse_test.gd 撰寫 gdUnit4 測試。這些測試在實作前應該失敗（紅燈）。只測 Colonist 本身的狀態；涉及 TaskDispatcher（分派、checkSelfCare、自動建立 REST 任務）的步驟留到之後的 PR，不要寫。

## 規格（STS 摘要，以此為準）
TC-COL-21（FR-COL-22）壓力達到 50 進入心理崩潰
- 前提：殖民者正在執行一般工作（BUILD，RUNNING），壓力 49。
- 壓力 49 → isCollapsed = false
- 壓力 50 → isCollapsed = true；canAcceptNormalWork() = false
- （「暫停一般工作並轉為休息」由 TaskDispatcher 負責，這次不測；改為：測試手動 startTask 一個 RUNNING 的 REST 任務）注入 5 秒 → 壓力 49

TC-COL-22（FR-COL-23、FR-COL-25）崩潰在壓力低於 30 時解除，休息持續到 20 才完成
- 前提：殖民者崩潰中，正在 REST（RUNNING）。
- 壓力 30 → isCollapsed = true
- 壓力 29 → isCollapsed = false；REST 仍是 RUNNING；canAcceptNormalWork() = false
- 壓力 21 → REST 未完成
- 壓力 20 → REST 的 status 為 TaskStatus.COMPLETED；canAcceptNormalWork() = true
- 另一情境：未崩潰、壓力 38、正在 REST：降到 37、29 時 REST 仍 RUNNING；降到 20 時 COMPLETED
- 壓力下降請用 updateVitals() 推進休息時間（休息每 5 秒壓力 −1，FR-COL-11），不要直接改 stress，這樣才測得到「休息中降到 20 才完成」。

TC-COL-23（FR-COL-24）HP 降到 0 進入死亡（只測 Colonist 部分）
- 前提：HP 1、飽食度 0。
- 注入 3 秒 → HP 0；isAlive = false；canAcceptNormalWork() = false
- 再注入 60 秒 → hp、satiety、stress 都不再變化

## 已確認的設計決定
1. 崩潰、解除崩潰、死亡在數值改變的當下就判定（stress、hp 的 setter），所以直接賦值 c.stress = 50 也會觸發。
2. 休息中壓力降到 20 以下時，由 Colonist 把 currentTask（REST）的 status 設為 TaskStatus.COMPLETED。
3. canAcceptNormalWork()：死亡、崩潰、或 currentTask 是尚未完成的 REST 時為 false，其他為 true。

## 參考
- 既有程式：src/colonist/colonist.gd、src/control/task.gd、task_status.gd、task_kind.gd
- 既有測試風格：tests/human/unit/colonist/colonist_vitals_test.gd（_make_colonist()、_start_running_task() 輔助函式）
- docs/req/SRS.md FR-COL-11、22～25；docs/uml/state-colonist.md 設計說明第 2、5 點

## 限制
- 只新增 tests/agent/unit/colonist/colonist_collapse_test.gd，不得修改 src/ 或其他測試。
- 如果 canAcceptNormalWork() 還不存在，在 src/colonist/colonist.gd 只加一個回傳 true 的骨架方法，讓測試能載入並因規則未實作而失敗；除此之外不要改 src/。
- 測試函式名稱照 STS：test_collapse_at_50、test_collapse_recovery、test_death。
- 不要 commit。

## 完成後回報
1. 執行測試的結果（addons/gdUnit4/runtest.cmd -a res://tests），確認新測試失敗、原有測試仍全過
2. 每個測試失敗的原因（應是「規則未實作」，不是語法錯誤或當掉）
3. 你對規格有疑問或做了假設的地方
```

### Agent 回報（摘要）

- 新增 `colonist_collapse_test.gd`，三個函式名稱照 STS；`colonist.gd` 只加回傳 true 的 `canAcceptNormalWork()` 骨架。
- 60 個測試、10 個失敗：新的 3 個測試共 9 個斷言因規則未實作而失敗；另 1 個是 `e25ee2d` 本來就留下的 TC-COL-16 紅燈。
- 發現命令列需加 `--godot_binary` 指定 Godot，且 gdUnit 預設在一個測試檔第一次失敗後跳過同檔其他測試，要加 `-c` 才會全部跑。
- 假設：TC-COL-23 多加「壓力 10、BUILD 進行中」，否則依 STS 原前提死後 60 秒本來就不會變，檢查必定通過；TC-COL-22 由壓力 50 休息降到 30 而非直接設 30；REST 完成後壓力是否繼續下降不測。

### 審查（張晏碩，Claude 協助）

- 期望值逐項對照 STS，符合；三個假設接受（TC-COL-23 的前提修改要同步到 STS）。
- 發現 agent 把 `colonist.gd` 整份換行轉成 CRLF，diff 顯示 289 行全改；已改回 LF，實際只多 7 行骨架。
- 要求補情境：死亡發生在一次長呼叫中間（`updateVitals(63.0)`），原本分兩次呼叫，第二次一開始就因 `isAlive` 為 false 而 return，測不到「死亡後剩下的時間不應再改變數值」。

### 補情境的 prompt 與回報

```text
審查意見（張晏碩）：test_death 請補一個情境：同樣的前提（HP 1、飽食度 0、壓力 10、BUILD 進行中），一次呼叫 updateVitals(63.0)。預期 hp 0、isAlive false、stress 仍為 10。原因：目前死亡和之後的 60 秒是分兩次呼叫，第二次呼叫一開始就會因 isAlive 為 false 而 return，測不到「死亡發生在一次長呼叫中間時，剩下的時間不應再改變數值」。請用新的殖民者變數（例如 c2），不要沿用 c。只改測試檔，不要 commit。完成後回報這個情境現在是否失敗。

另外：src/colonist/colonist.gd 的換行格式請保持 LF，不要轉成 CRLF（我已經改回來了，請不要再存一次那個檔案）。
```

回報：新情境失敗（isAlive 為 true、stress 為 13），代表第 3 秒死亡後剩下 60 秒的工作壓力照算。並提醒實作時 updateVitals() 的迴圈中也要檢查 isAlive。

## Session 3：實作

### Prompt

```text
你在 Godot 4.7.2（GDScript、gdUnit4 6.2.2）專案 group-waterfall 中工作（Windows），目前分支 test/colonist-collapse。這是軟體工程課的 Waterfall + AI 期末專題：測試已經先寫好，你的任務是實作程式讓測試通過。

## 任務
讓以下測試通過，其他既有測試維持通過：
- tests/agent/unit/colonist/colonist_collapse_test.gd（TC-COL-21、22、23：心理崩潰、休息完成、死亡）
- tests/human/unit/colonist/colonist_state_test.gd 的 test_starting_colonists（TC-COL-16：開局 3 名殖民者）

## 規格來源（以這些為準）
- docs/req/SRS.md：FR-COL-17、FR-COL-22～25
- docs/uml/class-colonist-control.md（Colonist）、docs/uml/state-colonist.md 設計說明第 2、5 點

## 已確認的設計決定
1. 崩潰、解除崩潰、死亡在數值改變的當下就判定（stress、hp 的 setter）：壓力 ≥ 50 進入崩潰；壓力 < 30 解除崩潰；HP 降到 0 時 isAlive = false。
2. 休息中（currentTask 是 RUNNING 的 REST）壓力降到 20 以下時，由 Colonist 把 currentTask 的 status 設為 TaskStatus.COMPLETED（FR-COL-25）。
3. canAcceptNormalWork()：死亡、崩潰、或 currentTask 是尚未完成的 REST 時回傳 false，其他回傳 true。
4. 死亡後 updateVitals() 不再改變任何數值，包括死亡發生在同一次呼叫的中間時，剩下的時間也不能再改變數值。
5. ColonistFactory.createStartingColonists()（src/colonist/colonist_factory.gd）回傳 A、B、C 三名殖民者，專長與耐受性照 FR-COL-17。專長和耐受性的數值寫成具名常數並標 FR 編號。

## 限制
- 不可以修改 tests/ 底下任何檔案。如果你認為測試有錯，停下來說明原因，不要改測試，也不要為了特定測試輸入寫特例。
- 只改 src/colonist/ 底下的檔案。暫停一般工作、建立自動休息任務、分派等屬於 TaskDispatcher，之後的 PR 才做，不要實作。
- 不要新增 UML 沒有的公開方法或欄位；輔助用的請用底線開頭的私有名稱（ColonistFactory 是已決定新增的類別）。
- 規則數值寫成具名常數並附 FR 編號，風格照 colonist.gd 既有的常數。
- 檔案換行保持 LF，不要轉成 CRLF。
- 不要 commit 或 push。

## 執行測試
& .\addons\gdUnit4\runtest.cmd --godot_binary "C:\Users\onnom\OneDrive\文件\Software Engineering\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -a res://tests -c
（-c 讓 gdUnit 在一個檔案失敗後仍繼續跑同檔其他測試）

## 完成後回報
1. 測試結果（Overall Summary 那行）
2. 改了哪些檔案、每段邏輯和常數對應哪條 FR
3. 你在規格中發現的不清楚之處，以及你自己做的決定（包括沒有測試覆蓋的行為）
```

### Agent 回報（摘要）

- 60 個測試全過；只改 `src/colonist/colonist.gd`、`colonist_factory.gd`，換行保持 LF。
- `colonist.gd`：新增 `COLLAPSE_STRESS_THRESHOLD = 50`（FR-COL-22）、`COLLAPSE_RECOVERY_STRESS_THRESHOLD = 30`（FR-COL-23）、`REST_COMPLETE_STRESS_THRESHOLD = 20`（FR-COL-25）、`DEATH_HP = 0`（FR-COL-24）；hp setter 判定死亡（不可復活）；stress setter 判定崩潰／解除，壓力下降時檢查休息完成；`canAcceptNormalWork()` 照決定 3；`updateVitals()` 每一步重新判斷工作／休息，死亡後停止迴圈；`_applyDueTicks()` 致死後立即 return。
- `colonist_factory.gd`：A、B、C 的 id、專長、耐受性共 15 個具名常數（FR-COL-17、18）。
- 自己做的決定：(a) 休息完成只在「壓力這次真的下降且 ≤ 20」時觸發，否則既有的 TC-COL-12（壓力 0 時休息回血）會壞；(b) CANCELED 的 REST 不擋一般工作；(c) 危機 tick 先扣 HP，若致死則不再加壓力；(d) 死亡後 setter 仍可直接賦值；(e) 計時器不歸零；(f) 直接設 `status = COMPLETED`，未使用尚未實作的 `Task.complete()`。並標出 b、c 沒有測試覆蓋。

## 審查結果

審查人：張晏碩（Claude 協助）。

- `git diff` 確認只改 `src/colonist/`，測試未修改；換行為 LF。
- Claude 把檔案放到最新 main（含 PR #25 A3）上獨立重跑：78 個測試全過。
- 手動 mutation：拿掉 `updateVitals()` 迴圈的 `and isAlive` → `test_death` 失敗（補的 63 秒情境抓到）；拿掉「飢餓致死後立即 return」→ **沒有測試失敗**（決定 c 沒有測試保護）。
- 結果：**接受**（程式碼未修改）。決定 a～f 全部接受：
  - a：實際遊戲中 REST 只由壓力 ≥ 38（FR-COL-28）或崩潰觸發，不會從 20 以下開始，只有 TC-COL-12 會遇到；寫入 SDS。
  - b、c：沒有測試，和 2026-12-19 紀錄的決定 1～4 一起在 B4 請 agent 補測試。
  - f：B4 實作 `Task.complete()` 後改用。
- 觀察：`colonist_factory.gd` 的 15 個常數可改成資料表，列為重構候選。
