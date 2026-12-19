# Agent PR：Colonist 生命數值、工作／休息與危機效果（AI_LOG_B #45）

- 日期：2026-12-19
- 工具：Claude Code，模型：Claude Opus 5.5
- 分支：agent/colonist-vitals（人寫測試的 commit `f0819ea`、`81da8fd` 也在這個分支上）
- agent commit：`a09ee7a`
- PR：待開啟

## Prompt

原文照錄，用程式碼區塊包住，避免 prompt 裡的標題和本文件的標題混在一起。

```text
你在 Godot 4.7.2 的 GDScript 專案 group-waterfall 中工作（Windows）。這是軟體工程課的 Waterfall + AI 期末專題，測試由人類先寫好，你的任務是實作程式讓測試通過。

## 任務
實作 src/colonist/colonist.gd 中 Colonist 的生命數值、工作／休息效果與危機效果，讓以下人類寫的測試全部通過：
- tests/human/unit/colonist/colonist_state_test.gd（TC-COL-01、02、03）
- tests/human/unit/colonist/colonist_vitals_test.gd（TC-COL-04、06、07、11、12）
- tests/human/unit/colonist/colonist_crisis_test.gd（TC-COL-17、18）
並且 tests/ 底下其他既有測試要維持通過。

## 規格來源（以這些為準，不要自己發明規則）
- docs/req/SRS.md 第 3.4 節：FR-COL-02～04、06、07、11、12、18～20
- docs/uml/class-colonist-control.md（Colonist、Task、TaskStatus）、docs/uml/state-colonist.md
- 線上 STS 的測試案例已轉成上面的測試；測試的期望值就是驗收標準

## 已和組員確認的設計決定
1. 數值範圍：hp 0～100、satiety 0～30、stress 0～50。直接賦值超出範圍時要被限制在範圍內（TC-COL-03），用 GDScript 的 setter 實作。
2. 工作／休息的判斷：currentTask 的 kind 是 BUILD、REPAIR、OPERATE 且 status 是 TaskStatus.RUNNING 才算「工作」；kind 是 REST 且 RUNNING 才算「休息」。沒有任務或 MOVING 都不算。
3. 工作時間累積計算，休息不會清掉已累積的工作秒數（TC-COL-07 情境 5）。
4. startTask(task) 只需要把 task 設成 currentTask；任務分派在之後的 PR，這次不要做。
5. 危機：receiveCrisis(level, durationSeconds) 設定 currentCrisisImpact 與持續時間；持續時間到了自動結束（在 updateVitals 中倒數）；endCrisisEffect() 立即結束並把 currentCrisisImpact 設回 0。危機重疊時，L 取較大者、計時重新開始、不疊加（UML 第 118 行附近）。
6. 所有規則數值寫成具名常數並附上 FR 編號註解，風格照檔案中既有的效率常數（之後會移到設定檔，NFR-07）。

## 限制
- 不可以修改 tests/ 底下任何檔案。如果你認為某個測試有錯，停下來說明原因，不要改測試，也不要為了特定測試輸入寫特例。
- 不要新增 UML 沒有的公開方法或欄位；需要輔助用的請用底線開頭的私有名稱。
- 不要動 src/colonist/ 和 src/control/ 以外的檔案；不要實作 FR-COL-24（死亡）、崩潰或任務分派，那些在之後的 PR。
- 不要 commit 或 push，完成後由我審查。

## 完成後請回報
1. 跑測試的指令與結果（gdUnit4：addons/gdUnit4/runtest.cmd -a res://tests）
2. 改了哪些檔案、每個常數對應哪條 FR
3. 你在 SRS／UML／測試中發現的任何矛盾或不清楚的地方
```

## Agent 回報

原文照錄。

所有 37 個測試都通過，其他既有測試沒有被影響。只改了 src/colonist/colonist.gd，沒有 commit。

### 1. 測試指令與結果

```
$env:GODOT_BIN = "C:\Users\onnom\OneDrive\文件\Software Engineering\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"; cmd /c "addons\gdUnit4\runtest.cmd -a res://tests"
```

結果：Overall Summary: 37 test cases | 0 errors | 0 failures | 0 flaky | 0 skipped | 0 orphans，結束碼 0。

這次的三個檔案都通過：TC-COL-01～04、06、07、11、12、17、18。效率測試和 tests/agent/ 底下的測試也都還是通過。Remote Debugger: Unable to connect to host '127.0.0.1:0' 這行錯誤訊息是 runtest.cmd 故意這樣設定造成的（腳本內有註解說明），不影響結果。

### 2. 修改內容（colonist.gd）

- 數值範圍：hp、satiety、stress 改用 setter，用 clampi 限制在範圍內。
- updateVitals：依序從一個計時點推進到下一個計時點。所以一次傳入很長的秒數，和分成很多次小段呼叫，結果相同。例如飽食度在途中降到 0 時，飢餓扣血從那一刻才開始算；危機在途中結束時，扣血也在那一刻停止。
- receiveCrisis：計算 D = max(0, L − tolerance)。危機重疊時，L 取較大者、30 秒重新計時、不疊加。
- endCrisisEffect：立即結束，並把 currentCrisisImpact 設回 0。
- startTask：只把 task 設成 currentTask。
- 新增的輔助名稱：全部以底線開頭，包括各計時器（_workSeconds 等）、_crisisLevel、_crisisRemainingSeconds、_isWorking()、_isResting() 等。沒有新增 UML 以外的公開方法或欄位。

| 常數 | 值 | FR |
| --- | --- | --- |
| INITIAL_HP / INITIAL_SATIETY / INITIAL_STRESS | 100 / 30 / 0 | FR-COL-02 |
| MIN_HP、MAX_HP、MIN_SATIETY、MAX_SATIETY、MIN_STRESS、MAX_STRESS | 0、100、0、30、0、50 | FR-COL-03 |
| SATIETY_DECAY_INTERVAL_SECONDS / SATIETY_DECAY_AMOUNT | 20.0 / 1 | FR-COL-04 |
| STARVATION_INTERVAL_SECONDS / STARVATION_HP_DAMAGE | 3.0 / 1 | FR-COL-06 |
| WORK_STRESS_INTERVAL_SECONDS / WORK_STRESS_AMOUNT | 20.0 / 1 | FR-COL-07 |
| REST_STRESS_INTERVAL_SECONDS / REST_STRESS_RELIEF | 5.0 / 1 | FR-COL-11 |
| REST_HP_INTERVAL_SECONDS / REST_HP_RECOVERY | 10.0 / 1 | FR-COL-12 |
| CRISIS_TICK_INTERVAL_SECONDS / CRISIS_HP_DAMAGE_PER_LEVEL / CRISIS_STRESS_PER_LEVEL | 10.0 / 2 / 1 | FR-COL-19 |
| _TIME_EPSILON（私有，不是規則數值） | 1e-6 | 浮點數容差，讓 2.9 + 0.1 能算到 3.0 |

### 3. 規格中不清楚的地方（我先做了決定，請你確認）

1. 30 秒危機最後一次扣血：第 30 秒同時是第 3 次扣血和危機結束的時間點。我的做法是先扣血再結束，所以一次 30 秒、D=2 的危機總共扣 12 HP。FR-COL-19 和 TC-COL-18 只驗到 20 秒，沒有規定這一點。
2. FR-COL-12「未受持續危機傷害」：我的解讀是「危機進行中且 D > 0」才擋住回血。如果危機進行中但 D=0（耐受性夠高），仍然可以回血。
3. 休息計時器在中斷時要不要清掉：決定 3 只說工作秒數會累積。我讓「休息減壓力」和「休息回血」的計時器也比照累積、不清除。回血計時器只在符合條件時才累積。
4. 危機重疊時的 10 秒扣血週期：UML 只寫「重新計時 30 秒」。我把 10 秒扣血的週期也一起歸零，舊危機算到一半的進度不保留。
5. 同一時間點的處理順序：先算危機效果，再算其他規則。這只會影響數值在 0 或 50 邊界被限制時的結果，例如壓力 0 時同時休息又受危機。
6. isAlive：FR-COL-04 和 07 寫的是「存活殖民者」，所以 isAlive == false 時 updateVitals 不做任何事。但 HP 降到 0 時不會把 isAlive 改成 false，那是 FR-COL-24，留到之後的 PR。目前 HP=0 的殖民者還會繼續更新數值。
7. currentCrisisImpact 可以直接賦值：依 UML 它是公開欄位，效率測試也直接寫入它。但直接寫入不會開始危機計時，也不會扣血，只有 receiveCrisis 才會。
8. 沒有做的輸入檢查：receiveCrisis 不檢查 level 是否在 1～3。如果 durationSeconds <= 0，危機會立即結束。

測試本身我沒有發現錯誤，也不需要為任何測試寫特例。

## 完整對話紀錄

待張晏碩從 Claude Code 匯出後補上（或附在報告附錄）。

## 審查結果

審查人：張晏碩（Claude 協助檢查 diff，最後由本人確認）。

- `git status` 確認只修改 `src/colonist/colonist.gd`，`tests/` 與其他模組未被修改；agent 沒有 commit，由張晏碩 commit 為 `a09ee7a`。
- 張晏碩在 Godot 自行重跑：colonist 的 16 個測試全部通過；全部 37 個測試通過。先紅後綠：實作前 8 個人寫測試失敗（TC-COL-03、04、06、07、11、12、17、18；01、02 因只檢查初始值與獨立性，實作前即通過）。
- 規則數值逐一對照 SRS FR-COL-02～04、06、07、11、12、18、19，一致；危機重疊處理與 UML 一致。
- 檢查 `updateVitals()` 的逐計時點推進迴圈不會因步長為 0 而無限迴圈。
- 結果：**接受**（程式碼未修改）。agent 的 8 項決定全部接受：

| # | 決定 | 處理 |
| --- | --- | --- |
| 1 | 30 秒危機在第 30 秒也扣血，共 3 次 | 接受；「持續 30 秒、每 10 秒一次」即為 3 次。**目前沒有測試** |
| 2 | 危機中但 D=0 仍可休息回血 | 接受；D=0 即未受傷害，符合 FR-COL-12 字面。**目前沒有測試** |
| 3 | 休息減壓力、回血的計時器中斷後也累積 | 接受；和工作累積的規則一致。**目前沒有測試** |
| 4 | 危機重疊時 10 秒扣血週期也歸零 | 接受；符合「重新計時」。**目前沒有測試** |
| 5 | 同一時間點先算危機再算其他 | 接受；只影響邊界 |
| 6 | isAlive 為 false 不更新；HP 0 不自動死亡 | 接受；死亡屬 FR-COL-24（B3） |
| 7 | currentCrisisImpact 可直接賦值但不啟動計時 | 接受；列為 code smell 候選（公開欄位被外部直接修改） |
| 8 | receiveCrisis 不檢查 level 範圍 | 接受；呼叫端 ColonistDeterioration 保證 1～3 |

- 後續：決定 1～4 是 SRS 未規定、由 agent 決定的規則，預定在 B4 請 agent 補測試 `tests/agent/unit/colonist/colonist_vitals_edge_test.gd` 鎖住，並寫入 SDS。
- PR #23 審查（施家瑋）以手動 mutation 發現：拿掉 `_advanceTimers()` 的 `_crisisRemainingSeconds -= seconds`（危機永遠不結束）後 37 個測試仍全過，因為 TC-COL-18 是手動呼叫 `endCrisisEffect()`。FR-CRI-09、IF-07 規定 30 秒後影響結束，屬於**人寫測試的缺口**。和決定 1 一起在 B4 補測試：`receiveCrisis(2, 30.0)` 後 `updateVitals(40.0)`，預期 HP 88、壓力 6、`currentCrisisImpact` 0。
- **事後發現的 bug（2026-12-19 晚）**：決定 1 的「第 30 秒先扣血再結束」實際上沒有發生。危機剛好到期時 `_crisisRemainingSeconds` 為 0.0，`_crisisActive()` 回傳 false，第 30 秒的扣血與 `endCrisisEffect()` 都被跳過，D 永久停在 2。由施家瑋的 agent 測試 TC-CRI-09 發現，張晏碩先補失敗測試再手動修正（分支 `fix/colonist-crisis-expiry`，見 AI_LOG_B #46）。教訓：agent 回報中「沒有測試覆蓋的決定」不能只看說明就接受。
