# Agent PR：TaskDispatcher 自我照顧任務建立與基本分派（AI_LOG_B #49～#51）

- 日期：2026-12-20
- 工具：Claude Code，模型：Claude Opus 5.5
- 分支：test/task-dispatcher（PR B4a）
- 人寫測試與骨架：`5a5a78d`（TC-COL-13、26；`Task` 完整欄位與 `TaskDispatcher` 骨架由 Claude 依 UML 提供）
- agent 寫的測試：`4e25312`（TC-CTL-02、03、08、10，session 1）
- agent 實作：待 commit（session 2，全新 session）
- PR：待開啟

範圍調整：TC-COL-14 需要中斷一般工作（B4b）與進食完成（B5），改到 B5；TC-CTL-07 是系統層級、需要主場景與移動，改到 B6。

UML 之外新增的方法（SDS 待補）：`TaskDispatcher.new(station, colonists)`、`getTasks()`、`tick(delta)`。

## Session 1：起草測試

### Prompt

```text
你在 Godot 4.7.2（GDScript、gdUnit4 6.2.2）專案 group-waterfall 中工作（Windows），目前分支 test/task-dispatcher。這是軟體工程課的 Waterfall + AI 期末專題。這次你只負責「寫測試」，不寫實作。

## 任務
依下面的 STS 摘要，在 tests/agent/unit/control/task_dispatcher_test.gd 撰寫 gdUnit4 測試。src/control/task.gd、task_dispatcher.gd 目前是骨架，所以這些測試在實作前應該失敗（紅燈）。

## 規格（STS 摘要，以此為準）
TC-CTL-02（FR-CTL-02）工作優先度 1～5，預設 3 → 函式 test_priority_range
- 不指定優先度建立工作 → priority = 3
- 優先度 1、5 → 建立成功（回傳的 Task 不是 null）
- 優先度 0、6 → 建立失敗（回傳 null）

TC-CTL-03（FR-CTL-03）分派順序：自我照顧 → 優先度高到低 → 建立先後 → 函式 test_dispatch_order
- 1 名可工作的殖民者；依序建立一般工作甲（優先度 3）、乙（5）、丙（5）；之後產生一項自動休息任務（壓力設 38 後呼叫 checkSelfCare）。
- 每完成一項再分派下一項：第 1 次 dispatch() → 自動休息；第 2 次 → 乙；第 3 次 → 丙；第 4 次 → 甲。

TC-CTL-08（FR-CTL-09）三類工作可選，未完成的工作可取消 → 函式 test_task_kinds_and_cancel
- 建立 BUILD、REPAIR、OPERATE 三項都成功。
- 取消一項尚未分派的工作後 dispatch() → 不被分派。
- 取消執行中的工作 → 殖民者停止該工作；之後不再分派它。

TC-CTL-10（FR-CTL-11、IF-01）依殖民者狀態判斷可分派的工作 → 函式 test_dispatch_eligibility
- 殖民者甲正常、乙心理崩潰（壓力 50）、丙死亡（HP 0）；有 3 項一般工作。
- dispatch() → 只有甲拿到一般工作；乙、丙沒有。
- 讀取甲的 IF-01 欄位：id、isAlive、isCollapsed、hp、satiety、stress、三項專長、tolerance、calculateEfficiency()。
- 甲飽食度降到 4 後，calculateEfficiency(TaskKind.BUILD) 讀到 0.8。

## 已確認的設計決定（測試要照這些寫）
1. TaskDispatcher.new(station, colonists) 建立；getTasks() 列出所有任務；tick(delta) 推進時間。
2. submitPlayerTask(kind, targetId, priority = 3, colonistId = "") 建立的工作狀態為 TaskStatus.PENDING_DELAY，tick() 累計滿 instructionDelaySeconds（1 秒）後變成 QUEUED，才能被分派。測試在分派前請先 tick(1.0)。
3. dispatch() 把可分派的 QUEUED 任務交給沒有進行中任務、且 canAcceptNormalWork() 為 true 的殖民者：呼叫 colonist.startTask(task)、設定 task.assignedColonistId，task.status 變成 RUNNING（移動之後的 PR 才做）。
4. 自我照顧任務（EAT、REST）由 checkSelfCare(colonistId) 建立，建立時 assignedColonistId 就是那位殖民者，status 為 QUEUED（沒有指令延遲），priority 標示為 5，isSelfCare() 為 true；dispatch() 只把它交給那位殖民者，而且即使他 canAcceptNormalWork() 為 false 也可以（崩潰的人要能休息）。
5. 「完成一項」在測試裡用 task.complete() 表示（status 變 COMPLETED），殖民者之後視為沒有進行中任務。
6. cancelTask(taskId) 把任務設為 CANCELED；如果有殖民者正在做，該殖民者的 currentTask 不再是 RUNNING 的這項任務。

## 參考
- src/control/（Task、TaskDispatcher 骨架、TaskKind、TaskStatus）、src/colonist/colonist.gd、src/station/station.gd
- 既有測試風格：tests/human/unit/control/self_care_test.gd
- docs/req/SRS.md FR-CTL-02、03、09、11、IF-01；docs/uml/class-colonist-control.md

## 限制
- 只新增 tests/agent/unit/control/task_dispatcher_test.gd，不得修改 src/ 或其他測試。
- 不要為了讓測試能跑而改 src/；如果骨架缺了什麼導致測試無法載入，停下來回報。
- 每個情境用獨立的變數，不要在情境之間共用 dispatcher 或殖民者。
- 檔案換行用 LF。
- 不要 commit。

## 執行測試
& .\addons\gdUnit4\runtest.cmd --godot_binary "C:\Users\onnom\OneDrive\文件\Software Engineering\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -a res://tests -c

## 完成後回報
1. 測試結果；確認新測試失敗、原有測試除了 self_care_test.gd（本來就紅）之外仍全過
2. 每個測試失敗的原因（應是「規則未實作」，不是語法錯誤或當掉）
3. 你對規格有疑問或做了假設的地方
```

### Agent 回報（摘要）

- 88 個測試、22 個斷言失敗：`task_dispatcher_test.gd` 4 個測試全紅（17 個斷言），`self_care_test.gd` 2 個本來就紅。失敗原因都是骨架回傳 null，任務缺失時情境提前結束，不會存取 null。
- 假設：優先度 0／6 被拒時 `getTasks()` 也要是空的；TC-CTL-03 休息完成後把壓力設為 20，避免分派時再次產生休息；取消的情境加了對照組（另一項照常被分派，證明是「跳過」而非 dispatch 什麼都沒做）；TC-CTL-10 同優先度取最先建立的；甲的建造專長設 0 讓飽食度 4 時效率剛好 0.8；IF-01 欄位從 `dispatcher.colonists` 讀取。

### 審查（張晏碩，Claude 協助）

- 期望值逐項對照 STS，符合；8 個假設全部接受。對照組的設計特別有價值。
- B3 漏 commit 的 `colonist_collapse_test.gd.uid` 一併補上。

## Session 2：實作

### Prompt

```text
你在 Godot 4.7.2（GDScript、gdUnit4 6.2.2）專案 group-waterfall 中工作（Windows），目前分支 test/task-dispatcher。這是軟體工程課的 Waterfall + AI 期末專題：測試已經先寫好，你的任務是實作程式讓測試通過。

## 任務
實作 src/control/task.gd 與 src/control/task_dispatcher.gd（目前是骨架），讓以下測試通過，其他既有測試維持通過：
- tests/human/unit/control/self_care_test.gd（TC-COL-13 自動進食任務建立、TC-COL-26 自動休息任務建立）
- tests/agent/unit/control/task_dispatcher_test.gd（TC-CTL-02、03、08、10）

## 規格來源（以這些為準）
- docs/req/SRS.md：FR-COL-13、FR-COL-14（只到「優先度標示為 5、排程先於一般工作」）、FR-COL-28、FR-CTL-02、03、09、11
- docs/uml/class-colonist-control.md（Task、TaskDispatcher 與設計說明）

## 已確認的設計決定
1. TaskDispatcher.new(station, colonists) 建立；getTasks() 回傳所有任務；tick(delta) 推進時間（這兩個方法是 UML 之外新增的）。
2. submitPlayerTask(kind, targetId, priority = 3, colonistId = "")：只接受 BUILD、REPAIR、OPERATE；優先度不在 1～5 時回傳 null 且不建立任務。建立的任務要有唯一的 id 與遞增的 creationOrder，狀態為 PENDING_DELAY；tick() 累計滿 instructionDelaySeconds（1 秒）後變 QUEUED。
3. checkSelfCare(colonistId)：
   - 飽食度 ≤ 8、而且 Station 的可用物資（getSupply()["available"]）≥ 1、而且這位殖民者沒有未結束的 EAT 任務時，建立一項 EAT（FR-COL-13）。
   - 壓力 ≥ 38、而且沒有未結束的 REST 任務時，建立一項 REST（FR-COL-28）。
   - 自我照顧任務建立時 assignedColonistId 就是該殖民者、priority = 5、狀態 QUEUED（沒有指令延遲）。死亡的殖民者不建立。
   - 「未結束」指狀態不是 COMPLETED 或 CANCELED。
4. Task.isSelfCare()：kind 是 EAT 或 REST 時為 true。Task.complete()、cancel() 分別把 status 設成 COMPLETED、CANCELED。
5. dispatch()：只處理「沒有進行中任務」的存活殖民者（currentTask 為 null 或已 COMPLETED／CANCELED）。
   - 先給他自己的 REST 任務；崩潰（canAcceptNormalWork() 為 false）的殖民者也可以拿 REST。
   - EAT 任務這次不分派，維持 QUEUED：開始進食前要先預留食物（FR-COL-10、26），那是之後的 PR。
   - 再依 FR-CTL-03 從 QUEUED 的一般工作中挑：優先度高的先，同優先度依 creationOrder；只給 canAcceptNormalWork() 為 true 的殖民者。
   - 分派時呼叫 colonist.startTask(task)、設定 task.assignedColonistId，status 設為 RUNNING。
6. cancelTask(taskId)：任務設為 CANCELED；如果有殖民者正在做它，讓該殖民者之後被視為沒有進行中任務。
7. 這次不做：中斷正在進行的工作與保留進度（FR-CTL-05～07）、等待原因（FR-CTL-12）、指定殖民者（colonistId 參數先記下即可）、食物預留與進食、移動。pause()、resume()、markWaiting()、activateAfterDelay()、interruptAndSaveProgress()、resumeTask()、settleReservation() 維持空方法。
8. src/colonist/colonist.gd 的 _completeRestIfDone() 目前直接設 currentTask.status = TaskStatus.COMPLETED；Task.complete() 實作後請改成呼叫它（B3 回報的決定 f），行為不變。

## 限制
- 不可以修改 tests/ 底下任何檔案。如果你認為測試有錯，停下來說明原因，不要改測試，也不要為了特定測試輸入寫特例。
- 只改 src/control/task.gd、src/control/task_dispatcher.gd，以及決定 8 的那一行 colonist.gd。
- 不要新增 UML 沒有的公開方法或欄位（決定 1 的兩個除外）；輔助用的請用底線開頭的私有名稱。
- 規則數值（8、38、5、1～5、1 秒）寫成具名常數並附 FR 編號。
- 檔案換行保持 LF。不要 commit 或 push。

## 執行測試
& .\addons\gdUnit4\runtest.cmd --godot_binary "C:\Users\onnom\OneDrive\文件\Software Engineering\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -a res://tests -c

## 完成後回報
1. 測試結果（Overall Summary 那行）
2. 改了哪些檔案、每段邏輯和常數對應哪條 FR
3. 你在規格中發現的不清楚之處，以及你自己做的決定（特別標出沒有測試覆蓋的行為）
```

### Agent 回報（摘要）

- 88 個測試全過；改了 `task.gd`、`task_dispatcher.gd`，以及 `colonist.gd` 一行（`_completeRestIfDone()` 改呼叫 `Task.complete()`）。
- 常數：`DEFAULT_INSTRUCTION_DELAY_SECONDS` 1.0（FR-CTL-04）、`MIN_PRIORITY`／`MAX_PRIORITY` 1／5（FR-CTL-02）、`SELF_CARE_PRIORITY` 5（FR-COL-14）、`EAT_SATIETY_THRESHOLD` 8、`EAT_MIN_AVAILABLE_FOOD` 1（FR-COL-13）、`REST_STRESS_THRESHOLD` 38（FR-COL-28）、`PLAYER_TASK_KINDS`（FR-CTL-09）。
- 自行決定（⚠️ 為 agent 自己標出沒有測試覆蓋）：`tick()` 不呼叫 `dispatch()`，FR-CTL-04 的「延遲結束後立即重新檢查分派」要由呼叫端做（否則 TC-CTL-03 會失敗）；`activateAfterDelay()` 仍空，延遲邏輯寫在 `tick()`；⚠️ 多名殖民者閒置時依陣列順序分派，未依專長配對；⚠️ 已結束或找不到的任務 `cancelTask` 不動作；⚠️ 取消執行中的任務不清空 `colonist.currentTask`（Colonist 沒有清空的公開方法），以 CANCELED 視為已結束；⚠️ 沒有 station 時可用食物視為 0；⚠️ 延遲設為 0 或負數時仍需下一次 `tick()` 才變 QUEUED；⚠️ `colonistId` 只記在私有欄位，尚未使用；⚠️ `getTasks()` 回傳複本。

## 審查結果

審查人：張晏碩（Claude 協助）。

- `git diff` 確認只改上述三個檔案，測試未修改。
- Claude 將檔案放到最新 main 上獨立重跑：88 個測試全過。
- 手動 mutation（6 個）：
  - 同優先度改成後建立者優先 → TC-CTL-03、10 失敗 ✅
  - 進食門檻 `<= 8` 改成 `< 8` → TC-COL-13 失敗 ✅
  - 拿掉 `canAcceptNormalWork()` 檢查 → TC-CTL-10 失敗 ✅
  - 拿掉 REST 去重 → TC-COL-26 失敗 ✅
  - **拿掉指令延遲（建立時直接 QUEUED）→ 沒有測試失敗**：延遲的測試 TC-CTL-04 排在 B4b，屆時應會抓到。
  - **死亡的殖民者也建立自我照顧任務 → 沒有測試失敗**：屬於 TC-COL-23 的分派部分，B4b 補。
- 結果：**接受**（程式碼未修改）。agent 的決定全部接受；需要後續處理的：
  - 主迴圈（B6）在 `tick()` 之後要呼叫 `dispatch()`，滿足 FR-CTL-04 的「立即重新檢查」。
  - 依專長配對的規則 SRS 沒有寫，先維持依陣列順序，寫入 SDS。
  - 取消時清空 `currentTask` 留到 B4b 實作 `pauseCurrentTask()` 時一起處理。
